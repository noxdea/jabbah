# frozen_string_literal: true

require "cgi/escape"

module Jabbah
  class Node
    VOID_ELEMENTS = %w[area base basefont bgsound br col embed frame hr img input keygen link meta param source
      track wbr].freeze
    # HTML parsers drop the first newline inside these.
    NEWLINE_ELEMENTS = %w[listing pre textarea].freeze
    # HTML parsers do not decode character references inside these.
    RAW_TEXT_ELEMENTS = %w[iframe noembed noframes script style xmp].freeze

    attr_accessor :parent
    attr_reader :type, :name, :attributes, :children, :data

    def initialize(type, name: nil, attributes: {}, data: nil)
      @type = type
      @name = name&.downcase
      @attributes = attributes.each_with_object({}) { |(key, value), result| result[key.to_s.downcase] = value }
      @data = data
      @children = []
      @parent = nil
    end

    def element? = type == :element
    def text? = type == :text
    def comment? = type == :comment
    def document? = type == :document

    def [](key)
      return @data if key.to_s == "text" && text?

      @attributes[key.to_s.downcase]
    end

    def []=(key, value)
      raise Error, "attributes are only available on elements" unless element?

      @attributes[key.to_s.downcase] = value
    end

    def add_child(child)
      child.remove if child.parent
      child.parent = self
      @children << child
      child
    end

    def prepend_child(child)
      child.remove if child.parent
      child.parent = self
      @children.unshift(child)
      child
    end

    def remove
      parent&.children&.delete(self)
      @parent = nil
      self
    end

    def each(&block)
      return enum_for(:each) unless block

      @children.each(&block)
    end

    def ancestors
      result = []
      current = parent
      while current
        result << current
        current = current.parent
      end
      result
    end

    def descendants(&block)
      nodes = []
      walk = lambda do |node|
        node.children.each do |child|
          nodes << child
          walk.call(child)
        end
      end
      walk.call(self)
      return nodes.each(&block) if block

      nodes.each
    end

    def at(selector)
      Selector.first(self, selector)
    end

    def search(selector)
      Selector.search(self, selector)
    end

    def text
      return data.to_s if text?
      return "" if %i[comment doctype].include?(type)

      children.map(&:text).join
    end

    def clone
      copy = Node.new(type, name: name, attributes: attributes.dup, data: data)
      children.each { |child| copy.add_child(child.clone) }
      copy
    end

    def to_html(indent: nil, level: 0)
      return serialize(+"") unless indent && children.any?(&:element?) && !NEWLINE_ELEMENTS.include?(name)

      if type == :document
        return children.map { |child| "#{indent * level}#{child.to_html(indent: indent, level: level)}" }.join("\n")
      end

      body = children.map { |child| "#{indent * (level + 1)}#{child.to_html(indent: indent, level: level + 1)}" }.join("\n")
      "<#{name}#{render_attributes}>\n#{body}\n#{indent * level}</#{name}>"
    end

    def inner_html
      children.each_with_object(+"") { |child, buffer| child.serialize(buffer) }
    end

    protected

    def serialize(buffer)
      case type
      when :document
        children.each { |child| child.serialize(buffer) }
      when :text
        raw = parent&.element? && RAW_TEXT_ELEMENTS.include?(parent.name)
        buffer << (raw ? data.to_s : CGI.escapeHTML(data.to_s))
      when :comment
        buffer << "<!--" << data.to_s << "-->"
      when :doctype
        buffer << "<!DOCTYPE " << (data || "html") << ">"
      when :element
        buffer << "<" << name << render_attributes << ">"
        return buffer if VOID_ELEMENTS.include?(name)

        first = children.first
        buffer << "\n" if first&.text? && NEWLINE_ELEMENTS.include?(name) && first.data.to_s.start_with?("\n")
        children.each { |child| child.serialize(buffer) }
        buffer << "</" << name << ">"
      end
      buffer
    end

    private

    def render_attributes
      attributes.map do |key, value|
        value.nil? ? " #{key}" : " #{key}=\"#{CGI.escapeHTML(value.to_s)}\""
      end.join
    end
  end
end
