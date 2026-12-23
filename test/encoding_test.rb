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
end
