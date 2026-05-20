require "test_helper"

class MagicLinkTest < ActiveSupport::TestCase
  test "valid link passes valid_for_auth?" do
    link = magic_links(:valid_link)
    assert link.valid_for_auth?
  end

  test "expired link fails valid_for_auth?" do
    link = magic_links(:expired_link)
    assert_not link.valid_for_auth?
  end

  test "used link fails valid_for_auth?" do
    link = magic_links(:used_link)
    assert_not link.valid_for_auth?
  end

  test "consume! sets used_at" do
    link = magic_links(:valid_link)
    assert_nil link.used_at
    link.consume!
    assert_not_nil link.reload.used_at
  end
end
