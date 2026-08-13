class Category < ApplicationRecord
  has_many :expenses, dependent: :destroy

  # Trims before validating, so "  Food  " is caught as a duplicate of "Food"
  # rather than saved as a second category that looks identical in the list.
  normalizes :name, with: ->(name) { name.strip }

  # The database already has a unique index on name and a length limit of 100.
  # Those stay as the real guarantee. Checking here as well means a duplicate
  # comes back as a 422 with a message the form can show, instead of the raw
  # database error that the index alone would produce.
  validates :name, presence: true,
                   length: { maximum: 100 },
                   uniqueness: { case_sensitive: false }
end
