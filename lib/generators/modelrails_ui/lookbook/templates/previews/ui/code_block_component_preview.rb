# frozen_string_literal: true

module UI
  # # Code block
  #
  # Some code, shown as it was written, that people can read, scroll and copy.
  #
  # ## Use when
  # - People read, compare or copy code, a command, a configuration file or some output.
  #
  # ## Don't use when
  # - It is one word inside a sentence. Write a `<code>` tag.
  # - It is one value to copy, such as a link or a token. Use `copy`.
  #
  # ## Accessibility contract
  # - **Guarantees:** a name, a Tab stop with `focus-ring`, and arrow keys that scroll a
  #   long line.
  # - **You supply:** a `title:` when a page has several blocks in the same language.
  #
  # ## Related
  # `copy` · `kbd` · `textarea`
  # @logical_path Data Display
  class CodeBlockComponentPreview < ViewComponent::Preview
    include UIHelper

    # The language is shown above the code.
    def default
    end
  end
end
