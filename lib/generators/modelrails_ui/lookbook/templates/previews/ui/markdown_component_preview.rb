# frozen_string_literal: true

module UI
  # # Markdown
  #
  # Text that people typed, also people you don't know, shown safely.
  #
  # ## Use when
  # - People type more than one line and you show it to others: a comment, a description.
  #
  # ## Don't use when
  # - Your own team writes the text with HTML in it. The tags would show as text.
  # - People write in an editor with buttons. That is Action Text.
  #
  # ## Accessibility contract
  # - **Guarantees:** real elements at 7:1, and the reading direction of the text's own
  #   language.
  # - **You supply:** a heading or a label near it that says what the text is.
  #
  # ## Related
  # `code_block` · `wysiwyg` · `chat_bubble`
  # @logical_path Data Display
  class MarkdownComponentPreview < ViewComponent::Preview
    include UIHelper

    # A comment someone typed.
    def default
    end
  end
end
