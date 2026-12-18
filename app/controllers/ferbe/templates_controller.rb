require "shellwords"

module Ferbe
  class TemplatesController < ApplicationController
    def edit
      template = edit_params[:template]
      return head :bad_request unless valid_path?(template[:path]) && valid_url?(edit_params[:url])

      @template = {
        content: File.read(template[:path]),
        path: template[:path],
        render_path: template[:render_path]
      }

      @url = edit_params[:url]
    end

    # :nocov: -> covered by manual system tests
    def edit_locally
      template_params = params.require(:template).permit(:path)

      editor = Shellwords.split(ENV["EDITOR"].to_s)

      if editor.any? && valid_path?(template_params[:path])
        head :ok if system(*editor, File.expand_path(template_params[:path]))
      else
        head :bad_request
      end
    end
    # :nocov:

    def update
      template_params = params.require(:template).permit(:path, :content)

      return head :bad_request unless valid_path? template_params[:path]

      File.write(template_params[:path], template_params[:content])
      render turbo_stream: turbo_stream.action(:refresh, "")
    end

    private

    def edit_params
      {
        template: params.require(:template).permit(:path, render_path: []),
        url: params.require(:url)
      }
    end

    def valid_path?(path)
      expanded_path = File.expand_path path

      File.readable?(expanded_path) &&
        view_path?(expanded_path) &&
        expanded_path.ends_with?(".erb")
    end

    def valid_url?(url)
      %w[http https].include?(URI.parse(url).scheme)
    rescue URI::InvalidURIError
      false
    end

    def view_path?(path)
      view_paths.any? { |view_path| path.starts_with?(view_path.to_s) }
    end
  end
end
