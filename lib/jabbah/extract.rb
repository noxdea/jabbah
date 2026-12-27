# frozen_string_literal: true

require "json"

module Jabbah
  # Finds the text of an article in a page. It removes what surrounds an article, and
  # then descends from the body to the smallest element that holds most of the prose.
  module Extract
    CLUTTER_ELEMENTS = %w[aside button dialog footer form input nav noscript script select style svg template textarea].freeze
    CLUTTER_ROLES = %w[alert banner complementary contentinfo dialog menu navigation search].freeze
    CLUTTER = /(?<![a-z])(?:
      ads?|advert\w*|banner|breadcrumbs?|comments?|cookie-\w+|disqus|footer|jp-relatedposts|masthead|menu|nav(?:bar|igation)?|
      newsletter|pager|pagination|popup|promo\w*|recommend\w*|related(?:posts?)?|shar(?:es?|ing|ebar|edaddy)|sidebar|signup|social|
      sponsor\w*|subscribe|toc|toolbar
    )(?![a-z])/x
    INLINE_ELEMENTS = %w[abbr b bdi bdo big cite code del dfn em font i ins kbd mark q s samp small span strike strong sub sup time tt u var].freeze
    CONTAINERS = %w[article body center div main section table tbody td tr].freeze
    AUTHOR_NAMES = %w[author dc.creator dcterms.creator dc:creator dcterms:creator parsely-author article:author].freeze
    SITE_NAME = /\A\s+[|\-–—»·]\s+/
    MAX_BYLINE = 100
    MINIMUM_TEXT = 25
    MOST = 0.75

    module_function

    # Returns the title, the byline, an excerpt, and the content: a copy of the element
    # that holds the article, without navigation, scripts, and sharing links.
    def article(document)
      doc = document.is_a?(Document) ? document : Document.parse(document)
      body = (doc.body || doc.root).clone
      byline = byline(doc, body)
      prose = remove_clutter(body)
      return nil if prose[body] < 40

      best = most_prose(body, prose)
      best.remove
      {title: title(doc), byline: byline, content: best, excerpt: normalize(best.text)[0, 240]}
    end

    # Leaves out the name of the site, which the headline on the page does not have.
    def title(doc)
      declared = [doc.at('meta[property="og:title"]')&.[]("content"), doc.title].map { |text| normalize(text) }.find { |text| !text.empty? }
      headlines = doc.search("h1, h2").map { |node| normalize(node.text) }.reject(&:empty?)
      return headlines.first unless declared

      headlines.find do |headline|
        rest = declared.delete_prefix(headline)
        rest.match?(SITE_NAME) && rest.length < headline.length
      end || declared
    end

    def byline(doc, body)
      metas = doc.search("meta").to_h { |node| [(node["name"] || node["property"]).to_s.downcase, node["content"]] }
      declared = [linked_authors(doc), *metas.values_at(*AUTHOR_NAMES)].map { |text| normalize(text) }
      declared.find { |text| !text.empty? && !text.match?(%r{\Ahttps?://}) } || shown_byline(body)
    end

    # The authors in the JSON-LD of the page.
    def linked_authors(doc)
      doc.search('script[type="application/ld+json"]').each do |script|
        data = JSON.parse(script.text)
        items = [data].flatten.grep(Hash).flat_map { |item| [item, *[item["@graph"]].flatten.grep(Hash)] }
        items.each do |item|
          next unless [item["@type"]].flatten.any? { |type| type.to_s.match?(/Article|Posting|Report/) }

          names = [item["author"]].flatten.filter_map { |author| author.is_a?(Hash) ? author["name"] : author }.grep(String)
          return names.join(", ") if names.any?
        end
      rescue JSON::ParserError
        next
      end
      nil
    end

    # Long texts are menus and boxes about the author. A name marked inside leaves out the date.
    def shown_byline(body)
      body.search('[rel~="author"], [itemprop~="author"], [class], [id]').each do |node|
        next unless node["rel"].to_s.match?(/\bauthor\b/i) || "#{node["itemprop"]} #{node["class"]} #{node["id"]}".match?(/author(?!i)|byline/i)

        text = visible_text(node)
        next if text.empty? || text.length >= MAX_BYLINE

        name = node.search('[rel~="author"], [itemprop~="name"]').map { |child| visible_text(child) }.find { |child| !child.empty? }
        return name || text
      end
      nil
    end

    def visible_text(node)
      copy = node.clone
      reject(copy) { |child| %w[button script style].include?(child.name) }
      normalize(copy.text)
    end

    # Returns the prose lengths of what is left. A wrapper can be named after what it
    # contains besides the article, or be hidden until a script runs, so an element with
    # most of the prose stays.
    def remove_clutter(body)
      reject(body) { |node| CLUTTER_ELEMENTS.include?(node.name) }
      prose = prose_lengths(body)
      half = prose[body] / 2
      reject(body) { |node| (hidden?(node) || clutter?(node)) && prose[node].to_i <= half }
      prose_lengths(body)
    end

    # Leaves code alone, because highlighters use class names such as "comment".
    def reject(node, &block)
      node.children.reject! { |child| child.comment? || (child.element? && block.call(child)) }
      node.children.each { |child| reject(child, &block) unless child.name == "pre" }
    end

    def hidden?(node)
      node.attributes.key?("hidden") || node["aria-hidden"] == "true" || node["style"].to_s.match?(/display\s*:\s*none/i)
    end

    def clutter?(node)
      return true if CLUTTER_ROLES.include?(node["role"].to_s.downcase)

      "#{node["id"] unless heading_id?(node)} #{node["class"]}".gsub(/([a-z])([A-Z])/, '\1 \2').downcase.match?(CLUTTER)
    end

    # Documentation tools name a section after its heading, such as "sharing-with-a-developer".
    def heading_id?(node)
      return false unless node["id"].to_s.count("-") > 1

      heading = node.children.find { |child| child.name&.match?(/\Ah[1-6]\z/) }
      heading && heading.text.downcase.scan(/[[:alnum:]]+/).join("-").start_with?(node["id"].downcase)
    end

    # The length of the prose in each element. Text in links does not count, because
    # lists of other pages consist of it, and neither do short labels.
    def prose_lengths(body)
      lengths = {}.compare_by_identity
      measure = lambda do |node|
        next [0, normalize(node.data).length] if node.text?
        next [0, 0] if node.name == "a"

        prose, inline = node.children.map(&measure).transpose.map(&:sum)
        next [prose.to_i, inline.to_i] if INLINE_ELEMENTS.include?(node.name)

        prose = prose.to_i + (inline.to_i < MINIMUM_TEXT ? 0 : inline)
        lengths[node] = prose
        [prose, 0]
      end
      measure.call(body)
      lengths
    end

    def most_prose(node, prose)
      enough = prose[node] * MOST
      while (child = node.children.select { |candidate| CONTAINERS.include?(candidate.name) }.max_by { |candidate| prose[candidate] })
        break if prose[child] < enough

        node = child
      end
      node
    end

    def normalize(text)
      text.to_s.gsub(/[[:space:]]+/, " ").strip
    end
  end
end
