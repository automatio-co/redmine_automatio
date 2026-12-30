require_relative '../test_helper'

class AutomatioTextTest < ActiveSupport::TestCase
  def test_a_comment_in_textile
    markdown = "## Answer\n\n**Yes**, see [the page](https://a.test/x).\n\n- one\n  - two **three**\n1. first"
    assert_equal markdown, RedmineAutomatio::Text.for_comment(markdown, 'common_mark')
    assert_equal "h2. Answer\n\n*Yes*, see \"the page\":https://a.test/x.\n\n* one\n** two *three*\n# first",
                 RedmineAutomatio::Text.for_comment(markdown, 'textile')
  end

  def test_the_words_of_a_refusal
    client = RedmineAutomatio::Client.new('k')
    client.stubs(:send_request).returns(stub(code: '402', body: '{"error":"No credits.","remedy":{"action":"Add some."}}', is_a?: false))
    error = assert_raises(RedmineAutomatio::Client::Error) { client.check_key }
    assert_equal 'No credits. Add some.', error.message
    assert_not error.passes?
    error = assert_raises(RedmineAutomatio::Client::Error) { RedmineAutomatio::Client.new('').check_key }
    assert_equal I18n.t(:automatio_no_key), error.message
  end
end
