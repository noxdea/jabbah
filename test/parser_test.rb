# frozen_string_literal: true

require_relative "test_helper"

class ParserTest < Minitest::Test
  def assert_fragment(expected, input)
    assert_equal expected, Jabbah.fragment(input).to_html
  end

  def test_nested_lists_and_tables_stay_nested
    list = "<ul><li>A<ul><li>B</li></ul></li><li>C</li></ul>"
    assert_fragment list, list
    assert_fragment "<table><tr><td><table><tr><td>x</td></tr></table></td><td>y</td></tr></table>",
      "<table><tr><td><table><tr><td>x</table><td>y</table>"
  end

  def test_table_sections_and_options_close_implicitly
    assert_fragment "<table><thead><tr><th>h</th></tr></thead><tbody><tr><td>d</td></tr></tbody></table>",
      "<table><thead><tr><th>h<tbody><tr><td>d</table>"
    assert_fragment "<select><option>a</option><optgroup><option>b</option></optgroup></select>",
      "<select><option>a<optgroup><option>b</select>"
  end

  def test_option_groups_follow_each_other
    assert_fragment "<select><optgroup><option>a</option></optgroup><optgroup><option>b</option></optgroup></select>",
      "<select><optgroup><option>a<optgroup><option>b</select>"
  end

  def test_ruby_annotations_follow_each_other
    assert_fragment "<ruby>漢<rp>(</rp><rt>kan</rt><rp>)</rp></ruby>", "<ruby>漢<rp>(<rt>kan<rp>)</ruby>"
    assert_fragment "<ruby><rb>a</rb><rb>b</rb><rt>1</rt><rtc>x<rt>2</rt></rtc></ruby>", "<ruby><rb>a<rb>b<rt>1<rtc>x<rt>2</ruby>"
    assert_fragment "<ruby>a<rt><p>1</p></rt><rt>2</rt></ruby>", "<ruby>a<rt><p>1<rt>2</ruby>"
  end

  def test_buttons_and_forms_do_not_nest
    assert_fragment "<button>a</button><button>b</button>", "<button>a<button>b"
    assert_fragment "<form><input><p>x</p></form>", "<form><input><form><p>x</form>"
    assert_fragment "<form>a</form><form>b</form>", "<form>a</form><form>b</form>"
  end

  def test_obsolete_empty_elements_do_not_swallow_what_follows
    assert_fragment "<bgsound><p>a</p><basefont>b<keygen>c<img src=\"x\">", "<bgsound><p>a</p><basefont>b<keygen>c<image src=x>"
  end

  def test_a_script_in_a_comment_may_contain_another_script
    [
      '<!-- document.write("<script src=x></script>"); -->', "<!--><script>", "<!-- a --><script>b", "a <!-- b"
    ].each { |code| assert_fragment "<script>#{code}</script>x", "<script>#{code}</script>x" }
  end

  def test_end_tags_do_not_escape_their_table_cell
    assert_fragment "<div><table><tr><td>ab</td><td>c</td></tr></table></div>",
      "<div><table><tr><td>a</div>b<td>c</table></div>"
  end

  def test_attribute_values_keep_angle_brackets_and_trailing_slashes
    assert_fragment '<a title="x&gt;y" href="/z">k</a>', '<a title="x>y" href=/z>k</a>'
    assert_fragment '<a href="http://x.test/">l</a>', "<a href=http://x.test/>l</a>"
    assert_fragment '<img src="x" alt="y">', '<img/src="x"alt=y>'
  end

  def test_named_and_numeric_character_references
    assert_equal "\u00A0©é – \uFFFD &x ¬it; < ≂̸ &zzz;",
      Jabbah.fragment("&nbsp;&copy;&eacute; &#150; &#x110000; &ampx &notit; &lt &NotEqualTilde; &zzz;").text
    assert_equal "\uFFFD", Jabbah.fragment("&##{"9" * 100_000};").text.delete("&#")
  end

  def test_query_strings_are_not_decoded_as_references
    assert_equal "?a=1&copy=2&b&lt=3", Jabbah.fragment('<a href="?a=1&copy=2&amp;b&lt=3">').at("a")["href"]
  end

  def test_markup_declarations_and_stray_delimiters
    assert_fragment "a<!--[if !mso]-->b<!--[endif]-->c", "a<![if !mso]>b<![endif]>c"
    assert_fragment "a<!---->b", "a<!-->b"
    assert_fragment "a<!--x-->b", "a<!--x--!>b"
    assert_fragment "a &lt; b", "a < </>b"
    assert_fragment "a<br>b", "a</br>b"
  end

  def test_input_ending_inside_a_tag_drops_the_tag
    assert_fragment "<p>see </p>", '<p>see <a href="https://exa'
  end

  def test_raw_text_round_trips_without_escaping
    source = "<style>a > b { content: '&amp;' }</style><script>if (a < b) {}</script>"
    assert_fragment source, source
  end

  def test_title_and_textarea_contain_only_text
    document = Jabbah.fragment("<title>a <b> &amp; c</title><textarea>\n\n<p></textarea>")

    assert_equal "a <b> & c", document.at("title").text
    assert_equal "\n<p>", document.at("textarea").text
    assert_equal document.text, Jabbah.fragment(document.to_html).text
  end

  def test_head_and_body_tags_are_optional_and_merged
    assert_equal '<html><head><title>T</title></head><body class="q">b</body></html>',
      Jabbah.parse("<html><head><title>T</title><body class=q>b</body></html>").to_html
    assert_equal '<html lang="en"><head></head><body id="a" class="c">xyz<p>after</p></body></html>',
      Jabbah.parse("<html lang=en>x<body id=a>y<body id=b class=c>z</body></html><p>after").to_html
  end

  def test_newlines_are_normalized
    assert_equal "a\nb\nc", Jabbah.fragment("a\r\nb\rc").text
  end

  def test_pathological_nesting_is_bounded
    document = Jabbah.parse("#{"<div>" * 20_000}x")

    assert_equal "x", document.text
    assert_equal 20_000, document.search("div").length
    assert_equal "x", Thread.new { Jabbah::Sanitize.clean(document).clone.text }.value
  end

  def test_inner_html_excludes_the_element_itself
    assert_equal "a <b>c</b>", Jabbah.fragment("<p>a <b>c</b></p>").at("p").inner_html
  end

  def test_indentation_leaves_preformatted_text_alone
    assert_equal "<div>\n  <pre>a <b>c</b>\n</pre>\n</div>",
      Jabbah.fragment("<div><pre>a <b>c</b>\n</pre></div>").to_html(indent: "  ")
  end

  def test_doctypes_count_only_at_the_start
    assert_match(/\A<!DOCTYPE html><html>/, Jabbah.parse("<!doctype>x").to_html)
    assert_nil Jabbah.parse("x<!DOCTYPE html>y").doctype
    assert_equal "html", Jabbah.parse("<!DOCTYPE html><!DOCTYPE foo>x").doctype
  end

  def test_input_ending_inside_a_comment_or_raw_text_keeps_it
    assert_fragment "a<!--b-->", "a<!--b"
    assert_fragment "<script>a</script>", "<script>a"
    assert_fragment "<style>a</style</style>", "<style>a</style"
    assert_fragment "<p></p>x<br>", "<p/>x<br/>"
    assert_fragment "<a>1</a><a>2</a><h1>3</h1><h2>4</h2>", "<a>1<a>2</a><h1>3<h2>4"
  end

  def test_numeric_references_at_the_borders_of_unicode
    {"&#x1F600;" => "\u{1F600}", "&#1114111;" => "\u{10FFFF}", "&#x10FFFF;" => "\u{10FFFF}", "&#x110000;" => "\uFFFD", "&#xD7FF;" => "\uD7FF",
      "&#xD800;" => "\uFFFD", "&#xDFFF;" => "\uFFFD", "&#xE000;" => "\uE000"}.each do |source, text|
      assert_equal text, Jabbah::Document.fragment(source).text, source
    end
  end

  def test_scripts_end_where_browsers_end_them
    {
      '<script>a="<script>"</script><p>x' => 'a="<script>"',
      "<script><!-- --> <!-- <script></script> --></script><p>x" => "<!-- --> <!-- <script></script> -->",
      "<script><!-- <script>a</script> b</script><p>x" => "<!-- <script>a</script> b",
      "<script><!-- <script></script> <script></script> --></script><p>x" => "<!-- <script></script> <script></script> -->"
    }.each do |source, script|
      document = Jabbah.parse(source)
      assert_equal [script, "x"], [document.at("script").text, document.at("p")&.text], source
    end
    assert_equal "a <!-- b", Jabbah.parse("<script>a <!-- b").at("script").text
  end

  def test_head_and_body_open_only_once
    {
      " \n<p>x" => "<html><head></head><body><p>x</p></body></html>",
      "" => "<html><head></head><body></body></html>",
      "<p>a<head>b" => "<html><head></head><body><p>ab</p></body></html>",
      "<p>a<body>b" => "<html><head></head><body><p>ab</p></body></html>",
      '<head lang="en"><title>T</title><p>x<head id="y">' => '<html><head lang="en"><title>T</title></head><body><p>x</p></body></html>',
      "<template><p>x</p></template><title>T</title>" => "<html><head><template><p>x</p></template><title>T</title></head><body></body></html>",
      "<noscript><p>x" => "<html><head><noscript></noscript></head><body><p>x</p></body></html>",
      "<form><form>x" => "<html><head></head><body><form>x</form></body></html>",
      "<title>T</title>\n<p>x" => "<html><head><title>T</title>\n</head><body><p>x</p></body></html>"
    }.each { |source, html| assert_equal html, Jabbah.parse(source).to_html, source }
  end

  def test_doctypes_nulls_and_damaged_attributes
    assert_equal "html", Jabbah.parse("<!doctypehtml>").doctype
    assert_equal '<!DOCTYPE html PUBLIC "x">', Jabbah.parse('<!-- c --><!DOCTYPE html PUBLIC "x"><!DOCTYPE other>').to_html[/<!DOCTYPE.*?>/]
    assert_equal 1, Jabbah.parse("<!DOCTYPE html><!DOCTYPE other>").children.count { |node| node.type == :doctype }
    fragment = ->(source) { Jabbah::Document.fragment(source).to_html }
    assert_equal "ab", fragment.call("a\0b")
    assert_equal '<a href="1">x</a>', fragment.call("<a HREF=1 href=2>x</a>")
    assert_equal "<p>a</p>", fragment.call("<p>a<a href=\"x>b")
    assert_empty Jabbah::Document.fragment("<p><![CDATA[]]></p>").at("p").children
    ["<p>\nx</p>", "<pre></pre>", "<pre><b>x</b></pre>"].each { |html| assert_equal html, fragment.call(html) }
  end

  def test_indentation_follows_the_depth
    html = Jabbah::Document.fragment("<ul><li><p><b>x</b></p></li></ul>").to_html(indent: "  ")
    assert_equal "<ul>\n  <li>\n    <p>\n      <b>x</b>\n    </p>\n  </li>\n</ul>", html
  end
end
