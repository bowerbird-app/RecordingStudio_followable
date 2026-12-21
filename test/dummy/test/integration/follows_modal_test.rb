# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class FollowsModalTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    sign_in @admin
    load Rails.root.join("db/seeds.rb")
  end

  test "home opens follows in a navigable modal and still links to the full page" do
    get root_path

    assert_response :success
    assert_select "a[href=?]", recording_studio_followable.follows_path, text: "See the full list"
    assert_select "button[type=button][data-modal-id=follows-browser]", text: "Browse follows"
    assert_select "#follows-browser[data-controller='flat-pack--modal flat-pack--navigable']" do
      assert_select "turbo-frame#follows-browser-screen[src=?][loading=lazy]", recording_studio_followable.follows_path
    end
  end
end
