# frozen_string_literal: true

require "strscan"
require_relative "entities"

module Jabbah
  # A tolerant subset of the WHATWG tree construction rules. It does not foster-parent
  # table content, insert implied tbody elements, or rebuild misnested formatting.
  class Parser
    # Deeper elements become siblings, so that recursive tree walks fit in a thread stack.
    MAX_DEPTH = 256
    HEADINGS = %w[h1 h2 h3 h4 h5 h6].freeze
    P_CLOSERS = (HEADINGS + %w[address article aside blockquote center dd details dialog dir div dl dt fieldset figcaption figure
      footer form header hgroup hr li listing main menu nav ol p plaintext pre search section summary table ul xmp]).to_set.freeze
    RAW_ELEMENTS = %w[iframe noembed noframes script style xmp].freeze
    RCDATA_ELEMENTS = %w[textarea title].freeze
    RAW_ENDS = (RAW_ELEMENTS + RCDATA_ELEMENTS).to_h { |name| [name, %r{(?=</#{name}[ \t\n\f/>])}i] }.freeze
    HEAD_ELEMENTS = %w[base basefont bgsound link meta noframes noscript script style template title].freeze
    SCRIPT_STEP = %r{<!--|-->|</?script(?=[ \t\n\f/>])}i
    DOCUMENT_ELEMENTS = %w[body head html].freeze

    SCOPE = %w[applet caption html marquee object table td template th].to_set.freeze
    BUTTON_SCOPE = (SCOPE + %w[button]).freeze
    LIST_SCOPE = (SCOPE + %w[dir menu ol ul]).freeze
    RUBY_SCOPE = (SCOPE + %w[ruby]).freeze
    TABLE_SCOPE = %w[html table template].to_set.freeze
    ROW_GROUPS = %w[caption colgroup tbody tfoot thead].freeze
    TABLE_PARTS = (ROW_GROUPS + %w[table td th tr]).freeze

    # Start tag => [open elements it implicitly closes, elements that shield them].
    IMPLIED_ENDS = {
      "li" => [%w[li], LIST_SCOPE],
      "dt" => [%w[dt dd], SCOPE + %w[dl]], "dd" => [%w[dt dd], SCOPE + %w[dl]],
      "td" => [%w[td th], TABLE_SCOPE], "th" => [%w[td th], TABLE_SCOPE],
      "tr" => [%w[tr caption colgroup], TABLE_SCOPE],
      **ROW_GROUPS.to_h { |name| [name, [ROW_GROUPS, TABLE_SCOPE]] },
      "option" => [%w[option], SCOPE + %w[select]], "optgroup" => [%w[optgroup option], SCOPE + %w[select]],
      "button" => [%w[button], SCOPE],
      "rb" => [%w[p rb rp rt rtc], RUBY_SCOPE], "rtc" => [%w[p rb rp rt rtc], RUBY_SCOPE],
      "rp" => [%w[p rb rp rt], RUBY_SCOPE], "rt" => [%w[p rb rp rt], RUBY_SCOPE]
    }.freeze

    def initialize(source, fragment:, context: "div")
      text = source.to_s.encode(Encoding::UTF_8, invalid: :replace, undef: :replace).scrub
      text = text.gsub(/\r\n?/, "\n") if text.include?("\r")
      text = text.delete("\0") if text.include?("\0")
      @scanner = StringScanner.new(text)
      @fragment = fragment
      @context = context.to_s.downcase
      @document = Node.new(:document)
      @stack = [@document]
      @open_counts = Hash.new(0)
      @phase = fragment ? :body : :initial
    end

    def parse
      scan
      open_body unless @phase == :body
      Document.new(@document)
    end

    private

    def scan
      until @scanner.eos?
        if (text = @scanner.scan(/[^<]+/))
          add_text(Entities.decode(text))
        elsif @scanner.skip(/<(?=[a-z])/i)
          add_tag
        elsif @scanner.skip(%r{</(?=[a-z])}i)
          close_tag
        elsif @scanner.skip(/<!--/)
          add_comment(read_comment)
        elsif (doctype = @scanner.scan(/<!doctype[^>]*>?/i))
          add_doctype(doctype[9..].delete_suffix(">").strip)
        elsif @scanner.skip(/<!\[CDATA\[/)
          add_text(read_until(/\]\]>/))
        elsif !@scanner.skip(%r{</>|<\?[^>]*>?})
          if @scanner.skip(%r{<!|</(?!\z)})
            add_comment(read_until(/>/))
          else
            add_text(@scanner.getch)
          end
        end
      end
    end

    def read_until(terminator)
      if (text = @scanner.scan_until(terminator))
        text.byteslice(0, text.bytesize - @scanner.matched_size)
      else
        rest = @scanner.rest
        @scanner.terminate
        rest
      end
    end

    def read_comment
      @scanner.skip(/-?>/) ? "" : read_until(/--!?>/)
    end

    def add_text(text)
      return if text.empty?

      unless @phase == :body
        if !text.match?(/[^ \t\n\f]/)
          return if @phase == :initial
        elsif !in_template?
          open_body
        end
      end
      append_text(@stack.last, text)
    end

    def append_text(node, text)
      if node.children.last&.text?
        node.children.last.data << text
      else
        node.add_child(Node.new(:text, data: +text))
      end
    end

    def add_comment(data)
      @stack.last.add_child(Node.new(:comment, data: data))
    end

    def add_doctype(data)
      return unless @fragment || (@phase == :initial && @document.children.none? { |node| node.type == :doctype })

      @document.add_child(Node.new(:doctype, data: data.empty? ? "html" : data))
    end

    def close_tag
      name = read_name
      return unless read_attributes
      return insert("br", {}) if name == "br"

      if name == "p"
        close_until([name], BUTTON_SCOPE)
      elsif name == "li"
        close_until([name], LIST_SCOPE)
      elsif HEADINGS.include?(name)
        close_until(HEADINGS, SCOPE)
      else
        close_until([name], TABLE_PARTS.include?(name) ? TABLE_SCOPE : SCOPE)
      end
    end

    def add_tag
      name = read_name
      attributes, self_closing = read_attributes
      return unless attributes
      return merge_document_element(name, attributes) if !@fragment && DOCUMENT_ELEMENTS.include?(name)
      return if name == "form" && @open_counts[name].positive? && !in_template?

      name = "img" if name == "image"

      close_implied(name) if @phase == :body
      node = insert(name, attributes)
      return if self_closing || Node::VOID_ELEMENTS.include?(name)

      @scanner.skip(/\n/) if Node::NEWLINE_ELEMENTS.include?(name)
      if RAW_ENDS.key?(name)
        read_raw_text(node)
      elsif @stack.length < MAX_DEPTH
        @stack << node
        @open_counts[name] += 1
      end
    end

    def insert(name, attributes)
      if @phase != :body && !in_template?
        HEAD_ELEMENTS.include?(name) ? open_head : open_body
      end
      @stack.last.add_child(Node.new(:element, name: name, attributes: attributes))
    end

    def read_raw_text(node)
      text = node.name == "script" ? scan_script : @scanner.scan_until(RAW_ENDS.fetch(node.name))
      unless text
        text = @scanner.rest
        @scanner.terminate
      end
      text = Entities.decode(text) if RCDATA_ELEMENTS.include?(node.name)
      append_text(node, text) unless text.empty?
      return if @scanner.eos?

      @scanner.skip(%r{</[a-z]+}i)
      read_attributes
    end

    # A script that hides itself in a comment may write another script, whose end tag does not end this one.
    def scan_script
      start = @scanner.pos
      depth = 0
      while @scanner.skip_until(SCRIPT_STEP)
        case @scanner.matched.downcase
        when "<!--"
          depth = 1 if depth.zero?
          # The dashes may already belong to the end, as in <!-->.
          @scanner.pos -= 2
        when "-->" then depth = 0
        when "<script" then depth = 2 if depth == 1
        else
          if depth == 2
            depth = 1
          else
            @scanner.pos -= @scanner.matched_size
            return @scanner.string.byteslice(start, @scanner.pos - start)
          end
        end
      end
      @scanner.pos = start
      nil
    end

    def read_name
      @scanner.scan(%r{[^ \t\n\f/>]+}).downcase
    end

    # Returns nil when the input ends inside the tag, which discards the tag.
    def read_attributes
      attributes = {}
      until @scanner.eos?
        return [attributes, true] if @scanner.skip(%r{[ \t\n\f/]*/>})
        return [attributes, false] if @scanner.skip(%r{[ \t\n\f/]*>})

        @scanner.skip(%r{[ \t\n\f/]+})
        next unless (name = @scanner.scan(%r{[^ \t\n\f/>][^ \t\n\f/>=]*}))

        name = name.downcase
        value = @scanner.skip(/[ \t\n\f]*=[ \t\n\f]*/) ? read_value : ""
        attributes[name] = Entities.decode(value, attribute: true) unless attributes.key?(name)
      end
      nil
    end

    def read_value
      if (quoted = @scanner.scan(/"[^"]*"|'[^']*'/))
        quoted.byteslice(1, quoted.bytesize - 2)
      elsif @scanner.match?(/["']/)
        @scanner.terminate
        ""
      else
        @scanner.scan(/[^ \t\n\f>]+/) || ""
      end
    end

    def close_implied(name)
      close_until(%w[p], BUTTON_SCOPE) if P_CLOSERS.include?(name)
      targets, shields = IMPLIED_ENDS[name]
      if targets
        nil while close_until(targets, shields)
      elsif @stack.last.name == name && name == "a" || HEADINGS.include?(name) && HEADINGS.include?(@stack.last.name)
        pop_to(@stack.length - 1)
      end
    end

    def close_until(names, shields)
      return if names.none? { |name| @open_counts[name].positive? }

      floor = @fragment || @phase == :initial ? 1 : 3
      position = @stack.length - 1
      while position >= floor
        name = @stack[position].name
        return pop_to(position) if names.include?(name)
        return if shields.include?(name)

        position -= 1
      end
    end

    def pop_to(position)
      @stack.slice!(position..).each { |node| @open_counts[node.name] -= 1 }
    end

    def in_template?
      @stack.any? { |node| node.name == "template" }
    end

    def html = @html ||= Node.new(:element, name: "html")
    def head = @head ||= Node.new(:element, name: "head")
    def body = @body ||= Node.new(:element, name: "body")

    def open_head
      return unless @phase == :initial

      @document.add_child(html)
      html.add_child(head)
      @stack = [@document, html, head]
      @phase = :head
    end

    def open_body
      open_head
      html.add_child(body)
      pop_to(3)
      @stack[2] = body
      @phase = :body
    end

    def merge_document_element(name, attributes)
      case name
      when "html" then merge_attributes(html, attributes)
      when "head"
        merge_attributes(head, attributes) unless @phase == :body
        open_head
      when "body"
        merge_attributes(body, attributes)
        open_body unless @phase == :body
      end
    end

    def merge_attributes(node, attributes)
      attributes.each { |name, value| node[name] = value unless node.attributes.key?(name) }
    end
  end
end
