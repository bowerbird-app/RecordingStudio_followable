# frozen_string_literal: true

require "test_helper"
require "fileutils"
require "tmpdir"
require "generators/recording_studio_followable/install/install_generator"

class InstallGeneratorTest < Minitest::Test
  INSTALL_TEMPLATE_PATH = File.expand_path(
    "../lib/generators/recording_studio_followable/install/templates/INSTALL.md",
    __dir__
  )

  def with_temp_app
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "app/assets/tailwind"))
      yield dir
    end
  end

  def build_generator(destination_root, options = {})
    RecordingStudioFollowable::Generators::InstallGenerator.new(
      [],
      options,
      destination_root: destination_root
    )
  end

  def test_mount_engine_uses_configured_mount_path
    generator = build_generator("/tmp", mount_path: "/addons/recording")
    routes = []

    generator.stub(:route, ->(value) { routes << value }) do
      generator.mount_engine
    end

    assert_equal ["mount RecordingStudioFollowable::Engine, at: \"/addons/recording\""], routes
  end

  def test_add_tailwind_source_injects_gem_sources_and_prints_flatpack_note
    with_temp_app do |dir|
      css_path = File.join(dir, "app/assets/tailwind/application.css")
      File.write(css_path, "@import \"tailwindcss\";\n")

      generator = build_generator(dir)
      messages = []

      Rails.stub(:root, Pathname.new(dir)) do
        generator.stub(:say, ->(message, color = nil) { messages << [message, color] }) do
          generator.add_tailwind_source
        end
      end

      css = File.read(css_path)
      assert_tailwind_sources_present(css)
      refute_flatpack_sources_written(css)
      assert_includes messages, [flatpack_install_note, :yellow]
    end
  end

  def test_add_tailwind_source_does_not_duplicate_existing_entries
    with_temp_app do |dir|
      css_path = File.join(dir, "app/assets/tailwind/application.css")
      File.write(css_path, <<~CSS)
        @import "tailwindcss";
        @source "../../vendor/bundle/**/recording_studio_followable/app/views/**/*.erb";
        @source "../../vendor/bundle/**/recording_studio_followable/app/components/**/*.erb";
        @source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/recording_studio_followable-*/app/views/**/*.erb";
        @source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/recording_studio_followable-*/app/components/**/*.erb";
      CSS

      generator = build_generator(dir)
      messages = []

      Rails.stub(:root, Pathname.new(dir)) do
        generator.stub(:say, ->(message, color = nil) { messages << [message, color] }) do
          generator.add_tailwind_source
        end
      end

      css = File.read(css_path)
      assert_tailwind_sources_present(css)
      assert_tailwind_sources_count(css, 1)
      refute_flatpack_sources_written(css)
      assert_includes messages, [flatpack_install_note, :yellow]
    end
  end

  def test_add_tailwind_source_reports_missing_tailwind_config
    with_temp_app do |dir|
      FileUtils.rm_rf(File.join(dir, "app/assets/tailwind"))
      generator = build_generator(dir)
      messages = []

      Rails.stub(:root, Pathname.new(dir)) do
        generator.stub(:say, ->(message, color = nil) { messages << [message, color] }) do
          generator.add_tailwind_source
        end
      end

      assert_includes messages, ["Tailwind CSS not detected. Skipping Tailwind configuration.", :yellow]
      assert_includes messages, ["If you use Tailwind, add these lines to your Tailwind CSS config:", :yellow]
      tailwind_source_lines.each do |line|
        assert_includes messages, ["  #{line}", :yellow]
      end
      flatpack_source_lines.each do |line|
        refute_includes messages, ["  #{line}", :yellow]
      end
      assert_includes messages, [flatpack_install_note, :yellow]
    end
  end

  def test_add_tailwind_source_reports_manual_configuration_when_import_is_missing
    with_temp_app do |dir|
      css_path = File.join(dir, "app/assets/tailwind/application.css")
      File.write(css_path, "@source \"../local/**/*.erb\";\n")
      generator = build_generator(dir)
      messages = []

      Rails.stub(:root, Pathname.new(dir)) do
        generator.stub(:say, ->(message, color = nil) { messages << [message, color] }) do
          generator.add_tailwind_source
        end
      end

      assert_equal "@source \"../local/**/*.erb\";\n", File.read(css_path)
      assert_includes messages, ["Could not find @import \"tailwindcss\" in your Tailwind config.", :yellow]
      assert_includes messages, ["Please manually add these lines to your Tailwind CSS config:", :yellow]
      tailwind_source_lines.each do |line|
        assert_includes messages, ["  #{line}", :yellow]
      end
      flatpack_source_lines.each do |line|
        refute_includes messages, ["  #{line}", :yellow]
      end
      assert_includes messages, [flatpack_install_note, :yellow]
    end
  end

  def test_show_readme_displays_install_guide_for_invoke_behavior
    generator = build_generator("/tmp")
    shown_templates = []

    generator.stub(:behavior, :invoke) do
      generator.stub(:readme, ->(template) { shown_templates << template }) do
        generator.show_readme
      end
    end

    assert_equal ["INSTALL.md"], shown_templates
  end

  def test_install_guide_includes_migration_and_host_setup_steps
    install_guide = File.read(INSTALL_TEMPLATE_PATH)

    assert_includes install_guide, "bin/rails generate recording_studio_followable:migrations"
    assert_includes install_guide, "bin/rails db:migrate"
    assert_includes install_guide, "notify_followers"
    assert_includes install_guide, "label_key:"
    assert_includes install_guide, "title_key:"
    assert_includes install_guide, "trigger_key:"
    assert_includes install_guide, "sample_params:"
    assert_includes install_guide, "Followable"
    assert_includes install_guide, "follow_button(recording)"
    assert_includes install_guide, "follow_target_url(recording)"
    assert_includes install_guide, "config.followed_url"
    assert_includes install_guide, "config.current_root"
    assert_includes install_guide, "config.page_size"
    assert_includes install_guide, "config.empty_state_title"
    assert_includes install_guide, "config.empty_state_icon"
    assert_includes install_guide, "follows_empty_state"
    refute_includes install_guide, "RecordingStudio v3"
  end

  private

  def assert_tailwind_sources_present(css)
    tailwind_source_lines.each do |line|
      assert_includes css, line
    end
  end

  def assert_tailwind_sources_count(css, count)
    tailwind_source_lines.each do |line|
      assert_equal count, css.scan(line).size
    end
  end

  def refute_flatpack_sources_written(css)
    flatpack_source_lines.each do |line|
      refute_includes css, line
    end
    refute_includes css, "FlatPack"
    refute_includes css, "flatpack"
  end

  def tailwind_source_lines
    [
      '@source "../../vendor/bundle/**/recording_studio_followable/app/views/**/*.erb";',
      '@source "../../vendor/bundle/**/recording_studio_followable/app/components/**/*.erb";',
      '@source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/' \
      'recording_studio_followable-*/app/views/**/*.erb";',
      '@source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/' \
      'recording_studio_followable-*/app/components/**/*.erb";'
    ]
  end

  def flatpack_source_lines
    [
      '@source "../../vendor/bundle/**/flatpack/app/components/**/*.{rb,erb}";',
      '@source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/flatpack-*/app/components/**/*.{rb,erb}";'
    ]
  end

  def flatpack_install_note
    "FlatPack writes its own Tailwind sources. Run `bin/rails generate flat_pack:install`."
  end
end
