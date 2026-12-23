# frozen_string_literal: true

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

    def title(doc)
      headline = normalize(doc.at('meta[property="og:title"]')&.[]("content"))
      return headline unless headline.empty?

      doc.title || doc.at("h1")&.text&.strip
    end

    def byline(doc, body)
      declared = normalize(doc.at('meta[name="author"]')&.[]("content"))
      return declared unless declared.empty? || declared.match?(%r{\Ahttps?://})

      body.descendants.find { |node| node.element? && "#{node["class"]} #{node["id"]}".match?(/author|byline/i) }&.text&.strip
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

      "#{node["id"]} #{node["class"]}".gsub(/([a-z])([A-Z])/, '\1 \2').downcase.match?(CLUTTER)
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
