# frozen_string_literal: true

require_relative "test_helper"

class SelectorTest < Minitest::Test
  DOCUMENT = Jabbah.fragment(<<~HTML)
    <main>
      <div class="a lead"><ul><li id="x" title="a, b]">1</li><li>2</li><li>3</li></ul></div>
      <h1 class="日本">h</h1><p>p</p><p data-x="">q</p>
      <ul><li><div><ul><li class="deep md:w">5</li></ul></div></li></ul>
    </main>
  HTML

  def select(selector) = DOCUMENT.search(selector).map { |node| node.text.strip }

  def test_pseudo_classes_follow_classes_and_ids
    assert_equal ["123"], select(".lead:first-child")
    assert_equal ["1"], select("#x:not(.y)")
  end

  def test_sibling_combinators
    assert_equal ["p"], select("h1 + p")
    assert_equal ["p", "q"], select("h1 ~ p")
    assert_empty select("p ~ h1")
  end

  def test_descendants_try_every_ancestor
    assert_equal ["5"], select("main > ul li.deep")
    assert_equal ["1", "2", "3"], select("main > .lead li")
  end

  def test_nth_expressions
    assert_equal ["2"], select(".lead li:nth-child(0n+2)")
    assert_equal ["1", "3"], select(".lead li:nth-child(2n+1)")
    assert_equal ["1", "2"], select(".lead li:nth-child(-n+2)")
    assert_equal ["2", "3"], select(".lead li:nth-last-child(-n + 2)")
  end

  def test_positions_among_the_same_type
    assert_equal ["p"], select("p:first-of-type")
    assert_equal ["q"], select("p:last-of-type")
    assert_equal ["q"], select("p:nth-of-type(2)")
  end

  def test_last_positions_among_the_same_type
    assert_equal ["p"], select("p:nth-last-of-type(2)")
    assert_equal ["h", "5"], select("main > :only-of-type:not(div)")
  end

  def test_elements_that_contain_or_precede_others
    assert_equal ["123"], select("div:has(#x)")
    assert_equal ["123"], select("div:has(> ul > li + #x, > ul > #x)")
    assert_equal ["h"], select("h1:has(+ p)")
    assert_equal ["123"], select("div:has(~ ul .deep)")
    assert_equal ["p", "q"], select("p:not(:has(~ div)):has(~ ul)")
    assert_equal ["5"], select("main > ul:has(ul:has(.deep))")
    ["div:has(> #x)", "p:has(~ h1)", "div:has()", "div:has(>)", "div:has("].each { |selector| assert_empty select(selector), selector }
  end

  def test_scope_is_the_element_that_is_searched
    list = DOCUMENT.at("main > ul")
    assert_equal ["5"], list.search(":scope > li").map { |node| node.text.strip }
    assert_equal ["body"], Jabbah.parse("<p>x</p>").search(":scope > body").map(&:name)
  end

  def test_attributes_can_ignore_case
    assert_equal ["1"], select('[title="A, B]" i]')
    assert_equal ["1"], select("[title^=A i]")
    assert_empty select('[title="A, B]"]')
    assert_empty select('[title="A, B]" s]')
  end

  def test_selector_lists_inside_is_and_not
    assert_equal ["2"], select(".lead li:not(#x, :last-child)")
    assert_equal ["h", "p", "q"], select("main > :is(h1, p)")
    assert_equal ["p", "q"], select("p:not(div > p)")
  end

  def test_non_ascii_escaped_and_quoted_names
    assert_equal ["h"], select(".日本")
    assert_equal ["5"], select('.md\:w')
    assert_equal ["1"], select('li[title="a, b]"]')
  end

  def test_empty_attribute_operands_match_nothing
    assert_equal ["q"], select("[data-x='']")
    assert_empty select("[data-x^='']")
  end

  def test_malformed_selectors_match_nothing
    ["", ">", "p >", "p:not(", "p[", "p!", ".", "p::before"].each { |selector| assert_empty select(selector), selector }
  end

  def test_at_returns_the_first_match
    assert_equal "2", DOCUMENT.at("li + li").text
    assert_nil DOCUMENT.at("table")
  end

  def test_attribute_operators
    html = Jabbah.fragment('<p lang="en-US" class="a b">1</p><p lang="english" class="ab">2</p><p>3</p>')
    {
      "[class$=b]" => "12", "[class$='']" => "", "[class*=' ']" => "1", "[class*='']" => "", "[class~=b]" => "1",
      "[lang|=en]" => "1", "[lang|=en-US]" => "1", "[lang!=en-US]" => "2", "p , p" => "123", ".\\61" => "1"
    }.each { |selector, text| assert_equal text, html.search(selector).map(&:text).join, selector }
  end

  def test_empty_root_and_only_children
    html = Jabbah.parse("<p></p><p><!-- c --></p><p> </p><p><b>1</b></p>")

    assert_equal ["<p></p>", "<p><!-- c --></p>"], html.search("p:empty").map(&:to_html)
    assert_equal ["html"], html.search(":root").map(&:name)
    assert_equal ["b"], html.search("body :only-child").map(&:name)
  end

  def test_nth_keywords_and_offsets
    {"odd" => "13", "even" => "2", "+2" => "2", "n+2" => "23", "2n - 1" => "13", "N" => "123", "x" => ""}.each do |nth, text|
      assert_equal text, select(".lead li:nth-child(#{nth})").join, nth
    end
  end

  def test_positions_that_only_some_formulas_reach
    tree = Jabbah::Document.fragment("<i>1</i><i>2</i><i>3</i><i>4</i><i>5</i><b>6</b><u>7</u>")
    {"i:nth-child(3n+1)" => "14", "i:nth-child(-2n+3)" => "13", "i:first-child" => "1", ":first-child" => "1", "i ~ i" => "2345", "b ~ b" => "",
      "i:has(+ b + u)" => "5", "i:has(+ i ~ b)" => "1234", "i:has(+ b)" => "5", ":is(b,)" => "6"}.each do |selector, text|
      assert_equal text, tree.search(selector).map(&:text).join, selector
    end
    document = Jabbah.parse("<p>x</p>")
    assert_equal ["html"], document.search(":scope").map(&:name)
    assert_empty document.at("body").search("html:scope")
  end
end
