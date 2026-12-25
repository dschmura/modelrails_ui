# frozen_string_literal: true

module UI
  # # Tree
  #
  # A nested list for things that hold other things, such as folders and pages.
  #
  # ## Use when
  # - People look through things nested three or more levels deep, or of uneven depth.
  #
  # ## Don't use when
  # - There are one or two levels. Use `list_group` or `accordion`.
  # - It is the main navigation of your app. Use `sidebar`.
  #
  # ## Accessibility contract
  # - **Guarantees:** `role="tree"` with your label as its name; each item says its
  #   level, its position and how many items sit beside it.
  # - **You supply:** a label for the tree, and item labels that differ from their
  #   neighbors.
  #
  # ## Related
  # `list_group` · `accordion` · `sidebar`
  # @logical_path Data Display
  class TreeComponentPreview < ViewComponent::Preview
    include UIHelper

    # Folders inside folders.
    def default
    end
  end
end
