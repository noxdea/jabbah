# Changelog

## Unreleased

- Add the `:has()`, `:scope`, `:only-of-type`, and `:nth-last-of-type()` pseudo-classes, and `i` after an attribute value to ignore case.
- Drop a byte order mark when `encoding:` is given too. It became text of the body and pulled the title and the styles out of the head.

## 0.1.2 — 2026-12-28

- Keep a script whole when it writes another script inside `<!-- -->`. The rest of its code became text of the page.
- Treat `keygen`, `bgsound`, `basefont`, and `frame` as empty elements, and read `image` as `img`.
- Do not nest `button`, `form`, `optgroup`, and ruby `rb`, `rt`, `rp`, and `rtc` elements whose end tags are missing.
- Take the byline of an article from JSON-LD, Dublin Core, and `article:author` too, prefer a marked name to the text around it, and
  do not mistake menus and boxes about the author for it.
- Leave the name of the site out of an article's title when the page has a headline without it.
- Keep a section of an article that is named after its heading, such as `sharing-with-a-team`.
- Keep `colspan`, `rowspan`, `start`, `reversed`, `value`, `datetime`, `align`, `open`, `cite`, and similar attributes, and `bdi`, `bdo`,
  `dfn`, `rb`, and `rtc` elements when sanitizing. Merged cells and list numbers were lost.

## 0.1.1 — 2026-12-24

- Decode every HTML named character reference, and numeric references as browsers do.
- Add the `+` and `~` combinators and the `:is()`, `:where()`, `:nth-last-child()`,
  `:first-of-type`, `:last-of-type`, and `:nth-of-type()` pseudo-classes, and accept
  selector lists in `:not()`.
- Add `Node#inner_html`.
- Keep nested lists and tables nested, honor omitted `</head>`, `</thead>`, and `</option>`
  tags, and merge repeated `<html>` and `<body>` tags.
- Read quoted attribute values that contain `>`, unquoted values that end in `/`, comments
  that end in `--!>`, declarations such as `<![if !mso]>`, and a stray `</>`, which raised
  `FrozenError`.
- Serialize `script` and `style` text without escaping it.
- Bound nesting to 256 levels, so deeply nested input no longer exhausts the stack.
- Keep the content of unknown elements when sanitizing instead of deleting it.
- Block remote images written as `/\host`, `https:host`, or `ftp:`, and relative images that
  `base_url:` makes remote. Allowlist URL schemes, and drop `http-equiv` metadata.
- Keep links with spaces or non-ASCII characters when `base_url:` is given.
- Decode legacy charsets as browsers do, keep the encoding of already decoded strings, and
  fall back to UTF-8 for unusable declarations, some of which raised an error.
- Match a pseudo-class after a class or ID, `:nth-child()` with an offset, and descendant
  selectors that need a more distant ancestor.
- Parse non-ASCII documents in linear time and evaluate selectors without reparsing them per node.
- Extract only the article: leave out navigation, scripts, styles, sharing links, comments,
  and related stories, and prefer the title and author that the page declares. `:content` is
  now a copy.
- Stop penalizing article candidates whose class merely contains "ad", such as `reading`.

## 0.1.0 — 2026-09-21

- Initial release.
