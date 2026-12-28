# frozen_string_literal: true

module Jabbah
  class Document
    attr_reader :encoding, :blocked_count

    def self.parse(input, encoding: :auto)
      text, detected = EncodingSupport.decode(input, encoding)
      document = Parser.new(text, fragment: false).parse
      document.instance_variable_set(:@encoding, detected)
      document
    end

    def self.fragment(input, context: "div")
      text, detected = EncodingSupport.decode(input, :auto)
      document = Parser.new(text, fragment: true, context: context).parse
      document.instance_variable_set(:@encoding, detected)
      document
    end

    def initialize(tree, encoding: Encoding::UTF_8)
      @tree = tree
      @encoding = encoding
      @blocked_count = 0
    end

    def root
      @tree.children.find(&:element?) || @tree
    end

    def children = @tree.children
    def head = root.element? ? root.children.find { |node| node.element? && node.name == "head" } : nil
    def body = root.element? ? root.children.find { |node| node.element? && node.name == "body" } : nil
    def title = at("title")&.text&.strip
    def doctype = @tree.children.find { |node| node.type == :doctype }&.data
    def text = @tree.text

    def at(selector)
      Selector.first(@tree, selector)
    end

    def search(selector)
      Selector.search(@tree, selector)
    end

    def each(&block) = @tree.each(&block)
    def to_html(indent: nil) = @tree.to_html(indent: indent)
    def clone = Document.new(@tree.clone, encoding: encoding)

    def mark_blocked!(count)
      @blocked_count = count
      self
    end
  end

  module EncodingSupport
    # Labels that Ruby does not know, or that browsers decode as a superset of the named
    # charset. See https://encoding.spec.whatwg.org/#names-and-labels.
    LABELS = {
      "ascii" => "Windows-1252", "us-ascii" => "Windows-1252", "latin1" => "Windows-1252",
      "iso-8859-1" => "Windows-1252", "iso-8859-9" => "Windows-1254", "tis-620" => "Windows-874",
      "shift_jis" => "Windows-31J", "shift-jis" => "Windows-31J", "sjis" => "Windows-31J",
      "x-sjis" => "Windows-31J", "euc-jp" => "CP51932", "x-euc-jp" => "CP51932",
      "euc-kr" => "CP949", "ks_c_5601-1987" => "CP949", "ksc5601" => "CP949",
      "gb2312" => "GB18030", "gbk" => "GB18030", "x-gbk" => "GB18030",
      "utf-16" => "UTF-8", "utf-16le" => "UTF-8", "utf-16be" => "UTF-8", "unicode" => "UTF-8"
    }.freeze

    module_function

    def decode(input, requested)
      source = input.to_s
      bytes = source.b
      # A byte order mark counts for more than what the caller was told.
      if bytes.start_with?("\xEF\xBB\xBF".b)
        return [bytes.byteslice(3..).force_encoding(Encoding::UTF_8).scrub, Encoding::UTF_8]
      end
      if bytes.start_with?("\xFF\xFE".b)
        return [bytes.byteslice(2..).force_encoding(Encoding::UTF_16LE).encode(Encoding::UTF_8, invalid: :replace), Encoding::UTF_16LE]
      end
      if bytes.start_with?("\xFE\xFF".b)
        return [bytes.byteslice(2..).force_encoding(Encoding::UTF_16BE).encode(Encoding::UTF_8, invalid: :replace), Encoding::UTF_16BE]
      end
      if requested != :auto
        encoding = Encoding.find(requested.to_s)
        return [bytes.force_encoding(encoding).encode(Encoding::UTF_8, invalid: :replace, undef: :replace), encoding]
      end
      return [source.encode(Encoding::UTF_8, invalid: :replace, undef: :replace), source.encoding] if decoded?(source)

      declared = bytes.byteslice(0, 4096)[/<meta[^>]+charset\s*=\s*["']?\s*([A-Za-z0-9._:-]+)/i, 1]
      (declared && decode_declared(bytes, declared)) || [bytes.force_encoding(Encoding::UTF_8).scrub, Encoding::UTF_8]
    end

    # The caller already converted the text, so a leftover charset declaration is stale.
    def decoded?(source)
      source.encoding != Encoding::BINARY && !source.ascii_only? && source.valid_encoding?
    end

    def decode_declared(bytes, label)
      declared = known_encoding(label)
      actual = known_encoding(LABELS.fetch(label.downcase, label))
      return unless actual

      text = bytes.dup.force_encoding(actual).encode(Encoding::UTF_8, invalid: :replace, undef: :replace).scrub
      [text, declared && !declared.name.start_with?("UTF-16") ? declared : actual]
    rescue Encoding::ConverterNotFoundError
      nil
    end

    def known_encoding(label)
      return if %w[locale external filesystem internal binary ascii-8bit].include?(label.downcase)

      Encoding.find(label)
    rescue ArgumentError
      nil
    end
  end
end
