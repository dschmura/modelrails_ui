# frozen_string_literal: true

module UI
  # # Toolbar
  #
  # A named row or column of controls that act on the same thing.
  #
  # ## Use when
  # - Three or more controls act on the same thing: an editor, a list, a picture.
  #
  # ## Don't use when
  # - There are only one or two controls. Put them on the page as they are.
  # - The items are links to other pages. Use `navbar` or `sidebar`.
  #
  # ## Accessibility contract
  # - **Guarantees:** `role="toolbar"` with your label as its name.
  # - **You supply:** a label, and a name for each control.
  #
  # ## Related
  # `button_group` · `toggle_group` · `menubar`
  # @logical_path Actions
  class ToolbarComponentPreview < ViewComponent::Preview
    include UIHelper

    # Toggles and a button that act on one text.
    def default
    end
  end
end
