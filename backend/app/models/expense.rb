class Expense < ApplicationRecord
  belongs_to :category

  validates :date, presence: true

  # You cannot have spent money on a day that has not happened yet. The date
  # picker also blocks this, but the browser is not something the API can rely
  # on, so the rule has to live here as well.
  #
  # allow_nil is needed because a missing date is the presence check's job. The
  # comparison would raise on nil rather than adding an error.
  validates :date,
            comparison: {
              less_than_or_equal_to: ->(_expense) { Date.current },
              message: "cannot be in the future"
            },
            allow_nil: true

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
