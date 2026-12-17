require "test_helper"
require "tempfile"

module Ferbe
  class TemplatesControllerTest < ActionDispatch::IntegrationTest
    include Engine.routes.url_helpers

    test "rejection of path outside Rails root" do
      patch template_url, params: {template: {path: "/some/path", content: "hello"}}
      assert_response :bad_request
    end

    test "protection from directory traversal" do
      Tempfile.create(["test", ".erb"]) do |file|
        depth = Rails.root.to_s.split(File::SEPARATOR).count
        traversal_dots = "../" * depth
        traversed_file = File.join(Rails.root.to_s, traversal_dots, file)

        patch template_url, params: {template: {path: traversed_file, content: "bar"}}
        assert_response :bad_request
      end
    end

    test "rejection of non-erb path" do
      Tempfile.create(["test", ".rb"], Rails.root.join("tmp")) do |file|
        patch template_url, params: {template: {path: file.path, content: "bar"}}
        assert_response :bad_request
      end
    end

    test "rejection of unreadable path" do
      path = Rails.root.join("tmp/non_existent.erb").to_s
      patch template_url, params: {template: {path: path, content: "bar"}}
      assert_response :bad_request
    end

    test "update valid path" do
      Tempfile.create(["test", ".erb"], Rails.root.join("app/views")) do |file|
        new_content = "new content"

        patch template_url, params: {template: {path: file.path, content: new_content}}

        assert_response :success
        assert_equal new_content, File.read(file.path)
      end
    end

    test "edit is available as turbo stream and html" do
      Tempfile.create(["test", ".html.erb"], Rails.root.join("app/views")) do |file|
        file.write "I am a template!"

        params = {template: {path: file.path, render_path: [file.path]}, url: "http://example.com"}

        get(edit_template_url, params:)
        assert_response :success

        get(edit_template_url, params:, as: :turbo_stream)
        assert_response :success
      end
    end

    test "rejection of editor for javascript url" do
      Tempfile.create(["test", ".html.erb"], Rails.root.join("app/views")) do |file|
        get edit_template_url,
          params: {template: {path: file.path, render_path: [file.path]}, url: "javascript:alert(document.domain)"}

        assert_response :bad_request
      end
    end

    test "rejection of editor for url with leading whitespace" do
      Tempfile.create(["test", ".html.erb"], Rails.root.join("app/views")) do |file|
        get edit_template_url,
          params: {template: {path: file.path, render_path: [file.path]}, url: " javascript:alert(document.domain)"}

        assert_response :bad_request
      end
    end

    test "edit_locally opens a valid path with an EDITOR that has arguments" do
      Tempfile.create(["test", ".erb"], Rails.root.join("app/views")) do |file|
        with_editor("true --wait") do
          post edit_locally_template_url, params: {template: {path: file.path}}
        end

        assert_response :ok
      end
    end

    test "edit_locally does not run shell code smuggled into the path" do
      Tempfile.create(["test", ".erb"], Rails.root.join("app/views")) do |file|
        Dir.mktmpdir do |dir|
          injected_path = File.join(Rails.root, "app/views", "$(touch injected)", "..", File.basename(file.path))

          with_editor("true") do
            Dir.chdir(dir) { post edit_locally_template_url, params: {template: {path: injected_path}} }
          end

          assert_not File.exist?(File.join(dir, "injected"))
        end
      end
    end

    test "rejection of editor for invalid template" do
      invalid_path = "some/invalid/file.txt"
      get edit_template_url,
        params: {template: {path: invalid_path, render_path: [invalid_path]}, url: "http://example.com"}
      assert_response :bad_request
    end

    private

    def with_editor(editor)
      original_editor = ENV["EDITOR"]
      ENV["EDITOR"] = editor
      yield
    ensure
      ENV["EDITOR"] = original_editor
    end
  end
end
