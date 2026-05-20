require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "valid with name and email" do
    user = User.new(name: "Ana", email: "ana@example.com")
    assert user.valid?
  end

  test "invalid without name" do
    user = User.new(email: "ana@example.com")
    assert_not user.valid?
    assert_includes user.errors[:name], "não pode ficar em branco"
  end

  test "invalid without email" do
    user = User.new(name: "Ana")
    assert_not user.valid?
  end

  test "invalid with duplicate email" do
    User.create!(name: "Ana", email: "ana@example.com")
    user = User.new(name: "Ana 2", email: "ANA@EXAMPLE.COM")
    assert_not user.valid?
  end

  test "normalizes email to lowercase" do
    user = User.create!(name: "Ana", email: "ANA@EXAMPLE.COM")
    assert_equal "ana@example.com", user.email
  end

  test "active scope excludes inactive users" do
    assert_includes User.active, users(:joao)
    assert_not_includes User.active, users(:inactive)
  end
end
