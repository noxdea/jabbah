# frozen_string_literal: true

require_relative "test_helper"

class SanitizeTest < Minitest::Test
  def clean(input, **options)
    Jabbah::Sanitize.clean(Jabbah.fragment(input), **options)
  end

  def test_unknown_elements_keep_their_sanitized_content
    assert_equal "<center>Hi <b>x</b></center>",
      clean('<center><font color=red onclick=x>Hi <b onclick=x>x</b><script>alert(1)</script></font></center>').to_html
    assert_equal "<p>x</p>", clean("<noscript><o:p><p>x</p></o:p></noscript><svg><style>y</style></svg>").to_html
  end

  def test_tables_lists_and_dates_keep_what_they_mean
    ['<table><thead><tr><th colspan="2" scope="col" align="right">a</th></tr></thead><tbody><tr><td rowspan="3" headers="x">b</td></tr></tbody></table>',
      '<ol start="3" reversed="" type="a"><li value="7">x</li></ol>', '<time datetime="2026-01-01">New Year</time>',
      '<bdo dir="rtl">abc</bdo><bdi>x</bdi><dfn>y</dfn>', '<details open=""><summary>s</summary>t</details>',
      '<blockquote cite="https://e.test/">x</blockquote>'].each { |html| assert_equal html, clean(html).to_html }
    assert_equal "<blockquote>x</blockquote>", clean('<blockquote cite="javascript:x">x</blockquote>').to_html
  end

  def test_only_known_schemes_survive
    %w[blob:x ms-msdt:/id view-source:x feed:javascript:x javascript&colon;x java&Tab;script:x &#1;javascript:x file:///x].each do |url|
      assert_nil clean(%(<a href="#{url}">x</a>)).at("a")["href"], url
    end
    %w[https://e.test/ mailto:a@e.test tel:+81 magnet:?x /x?a=b:c].each do |url|
      assert_equal url, clean(%(<a href="#{url}">x</a>)).at("a")["href"], url
    end
  end

  def test_remote_images_are_blocked_in_every_spelling
    ["//e.test/p.gif", '/\e.test/p.gif', '\\\\e.test/p.gif', "https:e.test/p.gif", "ht\ntps://e.test/p.gif", "ftp://e.test/p.gif"].each do |url|
      document = clean(%(<img src="#{url}">))

      assert_nil document.at("img")["src"], url
      assert_equal 1, document.blocked_count, url
    end
  end

  def test_relative_images_become_remote_when_resolved
    blocked = []
    document = clean('<img src="/p.gif">', base_url: "https://e.test/a/", on_blocked: ->(url) { blocked << url })

    assert_equal ["https://e.test/p.gif"], blocked
    assert_equal '<img data-blocked-src="https://e.test/p.gif">', document.to_html
    assert_equal "/p.gif", clean('<img src="/p.gif">').at("img")["src"]
    assert_equal "https://e.test/p.gif",
      clean('<img src="/p.gif">', base_url: "https://e.test/a/", profile: {allow_remote_images: true}).at("img")["src"]
  end

  def test_urls_with_spaces_and_non_ascii_characters_are_escaped
    base = "https://e.test/記事/"
    assert_equal "https://e.test/%E8%A8%98%E4%BA%8B/my%20file.html?q=a%7Cb",
      clean('<a href="my file.html?q=a|b">x</a>', base_url: base).at("a")["href"]
    assert_equal "https://e.test/日本", clean('<a href="https://e.test/日本">x</a>', base_url: base).at("a")["href"]
  end

  def test_unusable_base_urls_drop_relative_links
    ["relative/path", "https://["].each do |base|
      assert_nil clean('<a href="x">x</a>', base_url: base).at("a")["href"], base
    end
  end

  def test_metadata_cannot_redirect_or_misdeclare_the_output
    assert_equal '<meta charset="utf-8"><meta name="author" content="A">',
      clean('<meta http-equiv=refresh content="0;url=//e"><meta http-equiv=set-cookie content=a><meta charset=iso-2022-jp><meta name=author content=A>').to_html
  end

  def test_allow_accepts_symbols_and_strings_but_never_handlers
    assert_equal '<p foo="1" bar="2"></p>',
      clean("<p foo=1 bar=2 baz=3 onclick=x style=x></p>", allow: {:foo => true, "bar" => true, :onclick => true, :style => true}).to_html
  end

  def test_cleaning_leaves_the_original_document_alone
    source = Jabbah.fragment("<font><b onclick=x>y</b></font>")
    before = source.to_html
    Jabbah::Sanitize.clean(source)

    assert_equal before, source.to_html
  end

  def test_only_images_may_carry_base64_data
    source = "data:image/png;base64,iVBORw0KGgo="
    assert_equal %(<img src="#{source}">), clean(%(<img src="#{source}">)).to_html
    assert_equal '<img src="data:image/png;base64,iVBO">', clean('<img src="data:image/png;base64, iV BO">').to_html
    assert_equal "<a>x</a>", clean(%(<a href="#{source}">x</a>)).to_html
    ["data:image/svg+xml;base64,AAAA", "data:text/html,x", "data:image/png,x"].each do |url|
      assert_equal "<img>", clean(%(<img src="#{url}">)).to_html, url
    end
  end

  def test_links_drop_empty_and_embedded_addresses_and_keep_their_relations
    assert_equal "<a>x</a><a>y</a>", clean('<a href="cid:x">x</a><a href="">y</a>').to_html
    assert_equal '<a rel="nofollow noopener noreferrer" href="/x" target="_blank">x</a>',
      clean('<a rel="nofollow noopener" href="/x">x</a>').to_html
  end
end
