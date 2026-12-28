# frozen_string_literal: true

require_relative "test_helper"

class JabbahTest < Minitest::Test
  def test_recovers_malformed_html_and_serializes_escaped_text
    document = Jabbah.parse('<p>one <b>two<p>three &amp; four')

    assert_equal "html", document.root.name
    assert_equal 2, document.search("p").length
    assert_equal "one two", document.search("p").first.text
    assert_includes document.to_html, "three &amp; four"
  end

  def test_fragment_does_not_add_html_wrappers
    document = Jabbah.fragment("<li>A</li><li>B</li>")

    assert_equal "li", document.root.name
    assert_equal 2, document.search("li").length
  end

  def test_selectors_support_descendants_attributes_and_pseudos
    document = Jabbah.parse('<main><p class="lead" data-kind="x">A</p><p>B</p></main>')

    assert_equal 1, document.search("main > p.lead[data-kind='x']:first-child").length
    assert_equal 1, document.search("p:last-child").length
    assert_equal 2, document.search("main p").length
  end

  def test_encoding_uses_meta_charset
    bytes = "<meta charset='ISO-8859-1'><p>caf\xE9</p>".b
    document = Jabbah.parse(bytes)

    assert_equal Encoding::ISO_8859_1, document.encoding
    assert_equal "café", document.at("p").text
  end

  def test_sanitizer_removes_xss_and_reports_remote_images
    blocked = []
    input = '<script>alert(1)</script><p onclick="alert(1)"><img src="https://tracker.test/p.gif"><a href="javascript:alert(1)">link</a></p>'
    document = Jabbah::Sanitize.clean(input, on_blocked: ->(url) { blocked << url })

    refute_includes document.to_html.downcase, "script"
    refute_includes document.to_html.downcase, "onclick"
    refute_includes document.to_html.downcase, "javascript"
    assert_includes document.to_html, 'data-blocked-src="https://tracker.test/p.gif"'
    assert_equal ["https://tracker.test/p.gif"], blocked
    assert_equal 1, document.blocked_count
  end

  def test_sanitizer_preserves_cid_and_absolutizes_links
    document = Jabbah::Sanitize.clean('<img src="cid:logo"><a href="/guide">guide</a>', base_url: "https://example.test/docs/")

    assert_equal "cid:logo", document.at("img")["src"]
    assert_equal "https://example.test/guide", document.at("a")["href"]
    assert_equal "_blank", document.at("a")["target"]
    assert_equal "noopener noreferrer", document.at("a")["rel"]
  end

  def test_article_extraction_prefers_content_over_sidebar
    html = <<~HTML
      <html><head><title>Article title</title></head><body>
        <aside class="sidebar">#{"ad " * 100}</aside>
        <article class="article-content"><p>#{"Useful article text. " * 30}</p></article>
      </body></html>
    HTML

    result = Jabbah::Extract.article(html)

    refute_nil result
    assert_equal "Article title", result[:title]
    assert_equal "article", result[:content].name
    assert_includes result[:excerpt], "Useful article text"
  end

  def test_article_extraction_leaves_out_what_surrounds_the_prose
    prose = "<p>One sentence of the article, with a <a href='/x'>link</a>.</p>" * 10
    document = Jabbah.parse(<<~HTML)
      <html><head><title>Headline | Site</title><meta property="og:title" content="Headline"><meta name="author" content="Ada"></head>
      <body><nav><p>#{"Navigation text. " * 10}</p></nav><div class="with-sidebar">
      <article><h1>Headline</h1><div class="shareButtons"><p>Share this article with your friends</p></div>
      <div class="entry"><style>.x{}</style>#{prose}<img src="/a.png"><pre><span class="token comment"># code</span></pre><script>track()</script></div></article>
      <div class="related-posts"><p>#{"Another story. " * 10}</p></div></div>
      <div class="teasers">#{"<div><a href='/y'>A long headline of some other article</a></div>" * 30}</div></body></html>
    HTML
    before = document.to_html
    article = Jabbah::Extract.article(document)

    assert_equal %w[Headline Ada], article.values_at(:title, :byline)
    assert_equal "#{prose.tr("'", '"')}<img src=\"/a.png\"><pre><span class=\"token comment\"># code</span></pre>", article[:content].inner_html
    assert_equal before, document.to_html
  end

  def page(head, body) = "<html><head>#{head}</head><body>#{body}<div>#{"<p>#{"Plenty of prose, with commas. " * 5}</p>" * 3}</div></body></html>"

  def test_article_byline_comes_from_what_the_page_declares
    linked = '<script type="application/ld+json">{"@graph":[{"@type":"WebSite","author":"No"},{"@type":["NewsArticle"],"author":[{"name":"Ada"},{"name":"Bob"}]}]}</script>'
    {
      [linked, '<p class="byline">Cy</p>'] => "Ada, Bob",
      ['<script type="application/ld+json">{broken</script><meta name="dc.creator" content="Dee">', ""] => "Dee",
      ['<meta property="article:author" content="https://e.test/ada">', '<p class="byline">By <a rel="author" href="/a">Eve</a> on May 1<script>x()</script></p>'] => "Eve",
      ["", '<nav id="authorization">Sign in</nav><div class="author-box">' + "About the author. " * 10 + '</div><span class="author">Fay</span>'] => "Fay",
      ["", "<p>Nobody</p>"] => nil
    }.each { |(head, body), byline| byline ? assert_equal(byline, Jabbah::Extract.article(page(head, body))[:byline]) : assert_nil(Jabbah::Extract.article(page(head, body))[:byline]) }
  end

  def test_article_title_leaves_out_the_name_of_the_site
    {
      ["<title>How to Read | Site</title>", "<h1>Site</h1><h2>How to  Read</h2>"] => "How to Read",
      ["<title>Site | A Longer Section Name</title>", "<h1>Site</h1>"] => "Site | A Longer Section Name",
      ["<title>One: two - three</title>", "<h1>One</h1>"] => "One: two - three",
      ["", "<h1>Only a heading</h1>"] => "Only a heading"
    }.each { |(head, body), title| assert_equal title, Jabbah::Extract.article(page(head, body))[:title] }
  end

  def test_article_extraction_keeps_a_section_named_after_its_heading
    body = '<div id="sharing-with-a-team"><h2>Sharing with a team¶</h2><p>Give each one a copy, and ask for changes.</p></div>'
    assert_includes Jabbah::Extract.article(page("", "").sub("<div>", "<div>#{body}"))[:content].text, "Give each one"
  end

  def test_article_extraction_reads_text_without_paragraphs
    html = "<table><tr><td class='menu'>Home</td><td><font>#{"Plain text of an old page.<br>" * 9}</font></td></tr></table>"

    assert_equal "td", Jabbah::Extract.article(html)[:content].name
    assert_nil Jabbah::Extract.article("<ul>#{"<li><a href='/'>Only links to other pages here</a></li>" * 9}</ul>")
  end

  def test_article_extraction_does_not_mistake_words_containing_ad_for_adverts
    text = "Useful article text. " * 30
    html = %(<div class="ads"><p>#{text}</p></div><div class="reading"><p>#{text}</p></div>)

    assert_equal "reading", Jabbah::Extract.article(html)[:content]["class"]
  end

  def test_document_gives_its_parts
    document = Jabbah.parse("<!DOCTYPE html PUBLIC 'x'><!-- c --><title>T</title><p><b>x</b></p>")

    assert_equal "html PUBLIC 'x'", document.doctype
    assert_equal %w[head body], [document.head, document.body].map(&:name)
    assert_equal %i[doctype comment element], document.children.map(&:type)
    assert_equal document.children, document.each.to_a
    assert_equal ["p", "body", "html", nil], document.at("b").ancestors.map(&:name)
    assert_equal "x", document.at("p").at("b").text
    fragment = Jabbah.fragment("x")
    assert_nil fragment.head || fragment.body || fragment.doctype
  end

  def test_nodes_move_within_the_tree
    document = Jabbah.fragment("<ul><li>1</li><li>2</li></ul><p>3</p>")
    list, paragraph = document.children

    assert_equal "<ul><li>2</li><li>1</li></ul>", list.tap { |node| node.prepend_child(node.children.last) }.to_html
    list.add_child(list.children.first)
    list.prepend_child(paragraph)
    assert_equal "<ul><p>3</p><li>1</li><li>2</li></ul>", document.to_html
    assert_same list, paragraph.parent
    assert_nil paragraph.remove.parent
    assert_equal list.children, list.each.to_a
    assert_equal "<ul><li>1</li><li>2</li></ul>", document.to_html
  end

  def test_article_extraction_leaves_out_what_is_hidden
    ["hidden", 'aria-hidden="true"', 'style="display : none"', 'role="Navigation"'].each do |attribute|
      html = page("", "").sub("<div>", "<div><p #{attribute}>Not part of the article itself.</p>")
      refute_includes Jabbah::Extract.article(html)[:content].text, "Not part", attribute
    end
  end

  def test_nodes_give_their_data_children_and_descendants
    document = Jabbah.parse('<body text="red"><!-- c --><p>a<b>b</b></p></body>')
    comment, paragraph = document.body.children
    text = paragraph.children.first

    assert_equal [true, false], [comment.comment?, paragraph.comment?]
    assert_equal ["red", "a", nil], [document.body["text"], text["text"], text["other"]]
    assert_raises(Jabbah::Error) { text["class"] = "x" }
    child = Jabbah::Node.new(:element, name: "i")
    assert_same child, paragraph.add_child(child)
    names = []
    paragraph.each { |node| names << node.name }
    assert_equal [nil, "b", "i"], names
    assert_equal names, paragraph.each.map(&:name)
    found = []
    paragraph.descendants { |node| found << (node.name || node.data) }
    assert_equal ["a", "b", "b", "i"], found
    assert_equal 4, paragraph.descendants.count
  end

  def test_cleaned_elements_know_their_new_parent
    clean = Jabbah::Sanitize.clean("<p><custom><b>x</b></custom></p>")
    assert_equal "p", clean.at("b").parent.name
  end

  def test_article_extraction_takes_every_part_of_an_article
    sentence = "This is a long sentence of the article, with enough words. "
    parts = %w[first second].map { |name| "<section><p>#{name} #{sentence * 2}</p></section>" }.join
    article = Jabbah::Extract.article("<title>#{"Long title " * 12}</title><article>#{parts}</article>")
    assert_equal "article", article[:content].name
    assert_nil article[:content].parent
    assert_equal article[:content].text[0, 100], article[:excerpt][0, 100]
    assert_equal 240, article[:excerpt].length

    short = Jabbah::Extract.article("<title>#{"Long title " * 12}</title><p>#{sentence}</p>")
    refute_includes short[:content].text, "Long title"
    assert Jabbah::Extract.article("<p>#{"<b>four short words</b> " * 10}</p>")
  end

  def test_article_extraction_compares_names_with_headings
    kept = ->(id, heading) do
      html = "<article><p>#{"The article has many words. " * 8}</p><section id=\"#{id}\">#{heading}<p>#{"A section with words. " * 3}</p></section></article>"
      Jabbah::Extract.article(html)[:content].text.include?("A section")
    end
    assert kept.call("sharing-with-developers", "<h2>Sharing with developers</h2>")
    refute kept.call("related-posts", "<h2>Related posts</h2>")
    refute kept.call("comments", "<h2>Comments</h2>")
    refute kept.call("share-this-page", "<h2>Tell others</h2>")
    refute kept.call("share-this-page", "")
  end

  def test_article_byline_leaves_out_buttons
    article = Jabbah::Extract.article("<p class=\"byline\">By Ann <button>Follow</button><script>x()</script></p><p>#{"The article has many words. " * 8}</p>")
    assert_equal "By Ann", article[:byline]
  end

  def test_a_document_knows_its_encoding_and_outer_elements
    fragment = Jabbah.fragment("\xFF\xFE<\0p\0>\0a\0".b)
    assert_equal [Encoding::UTF_16LE, "a"], [fragment.encoding, fragment.text]
    assert_equal [Encoding::UTF_16LE, 0], [fragment.clone.encoding, fragment.blocked_count]
    assert_nil Jabbah.fragment("<div><p>x</p></div>").head
  end

  def test_adding_a_child_returns_it
    parent, first, last = Jabbah.fragment("<ul></ul><li>1</li><li>2</li>").children.to_a
    assert_same last, parent.add_child(last)
    assert_same first, parent.prepend_child(first)
    assert_equal "<ul><li>1</li><li>2</li></ul>", parent.to_html
  end
end
