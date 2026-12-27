# frozen_string_literal: true

require "uri"

module Jabbah
  module Sanitize
    # Removed together with their content. Other elements outside SAFE_ELEMENTS keep their content.
    DROP_ELEMENTS = %w[applet base datalist embed form frameset iframe link math noembed noframes object script select style svg template].freeze
    PROFILES = {
      docs: {allow_style: false, allow_remote_images: false},
      feed: {allow_style: false, allow_remote_images: false},
      mail: {allow_style: false, allow_remote_images: false}
    }.freeze
    DEFAULT = PROFILES[:docs]
    SAFE_ELEMENTS = %w[a abbr address article aside b bdi bdo big blockquote body br caption center cite code col colgroup dd del details dfn div dl dt em figcaption figure h1 h2 h3 h4 h5 h6 head header hgroup hr html i img ins kbd li main mark meta nav ol p pre q rb rp rt rtc ruby s samp section small span strike strong sub summary sup table tbody td tfoot th thead time title tr tt u ul var wbr].freeze
    GLOBAL_ATTRIBUTES = %w[aria-label aria-describedby aria-hidden class dir id lang role title].freeze
    ATTRIBUTES = %w[align alt charset cite colspan content datetime headers height href http-equiv id media name open rel reversed role
      rowspan scope span src start target type valign value width].freeze
    URL_ATTRIBUTES = %w[href src cite action poster].freeze
    SAFE_SCHEMES = %w[callto cid data ftp ftps geo gemini gopher http https irc ircs magnet mailto matrix news nntp sip sips sms tel urn webcal xmpp].freeze
    REMOTE_URL = %r{\A(?:(?:https?|ftps?):|//)}i

    module_function

    def clean(document, profile: :docs, allow: DEFAULT, base_url: nil, on_blocked: nil)
      source = document.is_a?(Document) ? document.clone : Document.parse(document)
      options = profile.is_a?(Hash) ? profile : PROFILES.fetch(profile.to_sym) { DEFAULT }
      allowed = (allow.is_a?(Hash) ? allow : DEFAULT).transform_keys(&:to_s)
      blocked = 0
      clean_children(source.instance_variable_get(:@tree)) do |node|
        sanitize_attributes(node, options, allowed, base_url) do |url|
          blocked += 1
          on_blocked&.call(url)
        end
      end
      source.mark_blocked!(blocked)
    end

    def clean_children(node, &clean_attributes)
      kept = node.children.flat_map do |child|
        next child unless child.element? || child.comment?
        next [] if child.comment? || DROP_ELEMENTS.include?(child.name) || (child.name == "meta" && child["http-equiv"])

        safe = SAFE_ELEMENTS.include?(child.name)
        clean_attributes.call(child) if safe
        clean_children(child, &clean_attributes)
        safe ? child : child.children
      end
      kept.each { |child| child.parent = node }
      node.children.replace(kept)
    end

    def sanitize_attributes(node, options, allowed, base_url)
      node.attributes.keys.each do |name|
        value = node[name]
        unless attribute_allowed?(name, node.name, allowed)
          node.attributes.delete(name)
          next
        end
        if name.start_with?("on") || name == "style"
          node.attributes.delete(name)
          next
        end
        if URL_ATTRIBUTES.include?(name)
          url = clean_url(value, base_url: base_url, attribute: name, node: node)
          if url == :invalid
            node.attributes.delete(name)
          elsif node.name == "img" && !options[:allow_remote_images] && url.match?(REMOTE_URL)
            node.attributes.delete(name)
            node["data-blocked-src"] = url
            yield url
          else
            node[name] = url
          end
        end
      end
      # Serialized documents are UTF-8, whatever the source declared.
      node["charset"] = "utf-8" if node.name == "meta" && node["charset"]
      if node.name == "a" && node["href"]
        node["target"] = "_blank"
        rel = node["rel"].to_s.split
        node["rel"] = (rel + %w[noopener noreferrer]).uniq.join(" ")
      end
    end

    def attribute_allowed?(name, _element, allowed)
      return true if GLOBAL_ATTRIBUTES.include?(name) || name.start_with?("aria-") || name.start_with?("data-")
      return true if allowed.is_a?(Hash) && allowed[name]

      ATTRIBUTES.include?(name)
    end

    def clean_url(value, base_url:, attribute:, node:)
      # Browsers trim C0 controls and spaces, and ignore tabs and newlines anywhere.
      original = value.to_s.delete("\t\n\r").gsub(/\A[\x00-\x20]+|[\x00-\x20]+\z/, "")
      return :invalid if original.empty?

      scheme = original.gsub(/[\x00-\x20]/, "")[/\A([a-z][a-z0-9+.-]*):/i, 1]&.downcase
      if scheme == "data"
        compact = original.delete(" ")
        return :invalid unless node.name == "img" && compact.match?(/\Adata:image\/(?:png|gif|jpe?g|webp);base64,[a-z0-9+\/=]+\z/i)
        return compact
      end
      return :invalid if scheme && !SAFE_SCHEMES.include?(scheme)
      return :invalid if attribute != "src" && scheme == "cid"

      url = original.gsub(/[\x00-\x20]/) { |character| format("%%%02X", character.ord) }
      return url if scheme

      # Browsers read a leading "/\" as "//", which names another host.
      url = url.sub(%r{\A[/\\]{2}}, "//")
      return url unless base_url

      URI.join(escape_url(base_url.to_s), escape_url(url)).to_s
    rescue URI::Error
      :invalid
    end

    def escape_url(url)
      url.gsub(/[^!#-;=?-Z_a-z~\[\]]|%(?!\h\h)/) { |character| character.bytes.map { |byte| format("%%%02X", byte) }.join }
    end
  end
end
