# frozen_string_literal: true

require_relative "test_helper"

class EncodingTest < Minitest::Test
  def test_declared_charsets_decode_as_browsers_do
    {
      "shift_jis" => "①～髙".encode("Windows-31J"),
      "x-sjis" => "日本".encode("Windows-31J"),
      "iso-8859-1" => "“q”".encode("Windows-1252"),
      "gb2312" => "中文镕".encode("GB18030"),
      "ks_c_5601-1987" => "한국".encode("CP949"),
      "iso-2022-jp" => "日本".encode("ISO-2022-JP")
    }.each do |label, bytes|
      document = Jabbah.parse("<meta charset=#{label}><p>".b + bytes.b)

      assert_equal bytes.encode("UTF-8"), document.at("p").text, label
    end
  end

  def test_unusable_declarations_fall_back_to_utf8
    %w[utf-7 utf-16 internal locale binary euc-tw no-such-charset].each do |label|
      document = Jabbah.parse("<meta charset=#{label}><p>日本".b)

      assert_equal "日本", document.at("p").text, label
      assert_equal Encoding::UTF_8, document.encoding, label
    end
  end

  def test_decoded_strings_keep_their_own_encoding
    assert_equal "日本", Jabbah.parse("<p>日本".encode("Shift_JIS")).at("p").text
    assert_equal "日本", Jabbah.parse("<meta charset=shift_jis><p>日本").at("p").text
  end

  def test_byte_order_marks_decide_the_encoding_and_are_dropped
    html = "<title>日本</title><p>x</p>"
    %w[UTF-8 UTF-16LE UTF-16BE].each do |name|
      [:auto, name, "Shift_JIS"].each do |requested|
        document = Jabbah.parse("\uFEFF#{html}".encode(name).b, encoding: requested)

        assert_equal "<html><head><title>日本</title></head><body><p>x</p></body></html>", document.to_html, [name, requested].inspect
        assert_equal Encoding.find(name), document.encoding
      end
    end
  end

  def test_a_requested_encoding_overrides_the_declared_one
    document = Jabbah.parse("<meta charset=utf-8><p>日本".encode("Shift_JIS").b, encoding: "Shift_JIS")

    assert_equal "日本", document.at("p").text
    assert_equal Encoding::Shift_JIS, document.encoding
  end
end
