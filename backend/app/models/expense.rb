class Expense < ApplicationRecord
  belongs_to :category

  # Newest expense date first. created_at breaks the tie so that an expense
  # added today shows above others with the same date, which is what the list
  # is meant to do.
  scope :recent_first, -> { order(date: :desc, created_at: :desc) }

  # Filters on the expense date. Filtering on created_at means an expense you
  # record now for a past month never shows up in that month.
  scope :for_month, ->(year, month) {
    start_date = Date.new(year, month, 1)
    where(date: start_date..start_date.end_of_month)
  }
end
