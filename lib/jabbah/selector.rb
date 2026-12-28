# frozen_string_literal: true

require "strscan"

module Jabbah
  module Selector
    # One compound selector, linked to the step on the left of its combinator.
    Step = Struct.new(:compound, :combinator, :previous)
    Compound = Struct.new(:tag, :ids, :classes, :attributes, :pseudos)

    SCOPE = Step.new(Compound.new(nil, [], [], [], [["scope", nil].freeze].freeze).freeze).freeze
    COMBINATORS = {">" => :child, "+" => :next, "~" => :subsequent}.freeze
    NTH_KEYWORDS = {"odd" => [2, 1], "even" => [2, 0]}.freeze
    IDENTIFIER = /(?:[\w-]|[^\x00-\x7F]|\\\h{1,6}\s?|\\[^\n])+/
    ATTRIBUTE = /\[\s*([^\s~|^$*!=\]]+)\s*(?:([~|^$*!]?=)\s*(?:"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)'|([^\]\s]*))\s*([is]\s*)?)?\]/mi

    module_function

    def search(root, expression)
      steps = Parser.new(expression).parse
      matcher = Matcher.new(root)
      root.descendants.select { |node| node.element? && matcher.any?(node, steps) }
    end

    def first(root, expression)
      steps = Parser.new(expression).parse
      matcher = Matcher.new(root)
      root.descendants.find { |node| node.element? && matcher.any?(node, steps) }
    end

    class Parser
      def initialize(expression)
        @scanner = StringScanner.new(expression.to_s)
      end

      # Returns the last step of every group, or nothing if the selector is malformed.
      def parse
        steps = parse_groups
        @scanner.eos? && steps ? steps : []
      end

      private

      def parse_groups(relative: false)
        groups = []
        loop do
          @scanner.skip(/\s+/)
          unless @scanner.eos? || @scanner.match?(/[,)]/)
            groups << (parse_group(relative) || (return nil))
          end
          return groups unless @scanner.skip(/\s*,/)
        end
      end

      def parse_group(relative)
        step = (SCOPE if relative)
        combinator = (COMBINATORS.fetch(@scanner.scan(/[>+~]/), :descendant) if relative)
        @scanner.skip(/\s+/)
        loop do
          compound = parse_compound
          return unless compound

          step = Step.new(compound, combinator, step)
          if (token = @scanner.scan(/\s*[>+~]\s*/))
            combinator = COMBINATORS.fetch(token.strip)
          else
            @scanner.skip(/\s+/)
            return step if @scanner.eos? || @scanner.match?(/[,)]/)

            combinator = :descendant
          end
        end
      end

      def parse_compound
        start = @scanner.pos
        compound = Compound.new(@scanner.skip(/\*/) ? nil : @scanner.scan(IDENTIFIER)&.downcase, [], [], [], [])
        loop do
          if (marker = @scanner.scan(/[#.]/))
            return unless (name = @scanner.scan(IDENTIFIER))

            (marker == "#" ? compound.ids : compound.classes) << unescape(name)
          elsif @scanner.scan(ATTRIBUTE)
            value = @scanner[3] || @scanner[4] || @scanner[5]
            compound.attributes << [@scanner[1].downcase, @scanner[2], value && unescape(value), @scanner[6]&.match?(/i/i)]
          elsif @scanner.skip(/:/)
            return unless (pseudo = parse_pseudo)

            compound.pseudos << pseudo
          else
            return @scanner.pos == start ? nil : compound
          end
        end
      end

      def parse_pseudo
        return unless (name = @scanner.scan(/:?[\w-]+/)&.downcase)
        return [name, nil] unless @scanner.skip(/\(/)

        argument = if %w[not is where has].include?(name)
                     parse_groups(relative: name == "has") || return
                   else
                     parse_nth(@scanner.scan(/[^)]*/))
                   end
        [name, argument] if @scanner.skip(/\)/)
      end

      def parse_nth(source)
        value = source.strip.downcase
        return NTH_KEYWORDS[value] if NTH_KEYWORDS.key?(value)
        return [0, value.to_i] if value.match?(/\A[+-]?\d+\z/)
        return unless (match = value.match(/\A([+-]?)(\d*)n(?:\s*([+-])\s*(\d+))?\z/))

        coefficient = match[2].empty? ? 1 : match[2].to_i
        [match[1] == "-" ? -coefficient : coefficient, "#{match[3]}#{match[4]}".to_i]
      end

      def unescape(text)
        text.gsub(/\\(?:(\h{1,6})\s?|(.))/m) { $1 ? Entities.numeric($1, 16) : $2 }
      end
    end

    # Caches sibling positions and partial matches for the duration of one search.
    class Matcher
      Siblings = Struct.new(:nodes, :positions)

      # siblings and types are the caches of an outer search in the same tree.
      def initialize(scope, siblings = {}.compare_by_identity, types = {}.compare_by_identity)
        @scope = scope
        @matches = {}.compare_by_identity
        @siblings = siblings
        @types = types
        @followed = {}.compare_by_identity
        @first_matches = {}.compare_by_identity
      end

      def any?(node, steps)
        steps.any? { |step| match?(node, step) }
      end

      private

      def match?(node, step)
        return false unless node&.element? && compound_match?(node, step.compound)
        return true unless step.previous

        matches = (@matches[step] ||= {}.compare_by_identity)
        matches.fetch(node) { matches[node] = related?(node, step.combinator, step.previous) }
      end

      def related?(node, combinator, step)
        case combinator
        when :child then match?(node.parent, step)
        when :next then !index(node).zero? && match?(siblings(node).nodes[index(node) - 1], step)
        when :subsequent
          first = first_match(node, step)
          !first.nil? && first < index(node)
        else
          ancestor = node.parent
          ancestor = ancestor.parent until ancestor.nil? || match?(ancestor, step)
          !ancestor.nil?
        end
      end

      def siblings(node)
        @siblings[node.parent || node] ||= begin
          nodes = (node.parent&.children || [node]).select(&:element?)
          Siblings.new(nodes, positions(nodes))
        end
      end

      def positions(nodes)
        nodes.each_with_index.with_object({}.compare_by_identity) { |(node, index), result| result[node] = index }
      end

      def index(node) = siblings(node).positions[node]

      def siblings_of_type(node)
        types = (@types[node.parent || node] ||= {})
        types[node.name] ||= begin
          nodes = siblings(node).nodes.select { |sibling| sibling.name == node.name }
          Siblings.new(nodes, positions(nodes))
        end
      end

      def first_match(node, step)
        cache = (@first_matches[step] ||= {}.compare_by_identity)
        cache.fetch(node.parent) { cache[node.parent] = siblings(node).nodes.index { |sibling| match?(sibling, step) } }
      end

      def compound_match?(node, compound)
        return false if compound.tag && node.name != compound.tag
        return false unless compound.ids.all? { |id| node["id"] == id }
        return false unless compound.classes.empty? || (compound.classes - node["class"].to_s.split).empty?

        compound.attributes.all? { |attribute| attribute_match?(node, attribute) } &&
          compound.pseudos.all? { |name, argument| pseudo_match?(node, name, argument) }
      end

      def attribute_match?(node, (name, operator, expected, ignore_case))
        actual = node[name]
        return !actual.nil? if operator.nil?
        return false if actual.nil?

        actual, expected = actual.downcase(:ascii), expected.downcase(:ascii) if ignore_case
        case operator
        when "=" then actual == expected
        when "!=" then actual != expected
        when "^=" then !expected.empty? && actual.start_with?(expected)
        when "$=" then !expected.empty? && actual.end_with?(expected)
        when "*=" then !expected.empty? && actual.include?(expected)
        when "~=" then actual.split.include?(expected)
        when "|=" then actual == expected || actual.start_with?("#{expected}-")
        else false
        end
      end

      def pseudo_match?(node, name, argument)
        case name
        when "root" then node.name == "html"
        when "empty" then node.children.none? { |child| child.element? || (child.text? && !child.data.empty?) }
        when "first-child" then from_start?(node, siblings(node), [0, 1])
        when "last-child" then from_end?(node, siblings(node), [0, 1])
        when "scope" then node.equal?(@scope) || (@scope.document? && node.name == "html")
        when "only-child" then siblings(node).nodes.length == 1
        when "only-of-type" then siblings_of_type(node).nodes.length == 1
        when "nth-child" then from_start?(node, siblings(node), argument)
        when "nth-last-child" then from_end?(node, siblings(node), argument)
        when "first-of-type" then from_start?(node, siblings_of_type(node), [0, 1])
        when "last-of-type" then from_end?(node, siblings_of_type(node), [0, 1])
        when "nth-of-type" then from_start?(node, siblings_of_type(node), argument)
        when "nth-last-of-type" then from_end?(node, siblings_of_type(node), argument)
        when "has" then !argument.nil? && has?(node, argument)
        when "not" then !argument.nil? && !any?(node, argument)
        when "is", "where" then !argument.nil? && any?(node, argument)
        else false
        end
      end

      def has?(node, steps)
        steps.any? do |step|
          first, *others = combinators(step)
          case first
          when :next then follows?(node, step, others.include?(:subsequent) ? nil : 1 + others.count(:next))
          when :subsequent then index(node) < end_of_followed(node, step)
          else contains?([node], step, node)
          end
        end
      end

      def combinators(step)
        result = []
        until step.equal?(SCOPE)
          result.unshift(step.combinator)
          step = step.previous
        end
        result
      end

      # Whether one of the next siblings, or something inside them, matches.
      def follows?(node, step, count)
        nodes = siblings(node).nodes
        nodes = nodes[index(node) + 1, count || nodes.length]
        nodes.any? { |sibling| matcher_for(node).any?(sibling, [step]) } || contains?(nodes, step, node)
      end

      def contains?(nodes, step, scope)
        matcher = matcher_for(scope)
        nodes.any? { |node| node.descendants.any? { |item| item.element? && matcher.any?(item, [step]) } }
      end

      # What follows one element also follows those before it, so one search finds where that ends.
      def end_of_followed(node, step)
        cache = (@followed[step] ||= {}.compare_by_identity)
        cache[node.parent || node] ||= begin
          nodes = siblings(node).nodes
          (0...nodes.length).bsearch { |position| !follows?(nodes[position], step, nil) } || nodes.length
        end
      end

      def matcher_for(scope)
        return @inner if @inner && @inner_scope.equal?(scope)

        @inner_scope = scope
        @inner = Matcher.new(scope, @siblings, @types)
      end

      def from_start?(node, siblings, nth) = nth?(siblings.positions[node] + 1, nth)
      def from_end?(node, siblings, nth) = nth?(siblings.nodes.length - siblings.positions[node], nth)

      def nth?(position, argument)
        step, offset = argument
        return false unless step
        return position == offset if step.zero?

        ((position - offset) % step).zero? && (position - offset) / step >= 0
      end
    end
  end
end
