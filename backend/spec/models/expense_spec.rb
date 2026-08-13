require 'rails_helper'

RSpec.describe Expense, type: :model do
  let!(:category) { Category.create!(name: "Food") }

  describe "the factory" do
    it "creates a valid expense" do
      expect(create(:expense)).to be_persisted
    end
  end

  # These specs deliberately set created_at to something different from date.
  # The seed data always sets them to the same value, which is why the bug is
  # invisible when you click around the app.
  describe "date" do
    it "is required" do
      expense = build(:expense, date: nil)

      expect(expense).not_to be_valid
      expect(expense.errors[:date]).to include("can't be blank")
    end

    it "allows today" do
      expect(build(:expense, date: Date.current)).to be_valid
    end

    it "allows a date in the past" do
      expect(build(:expense, date: Date.current - 1)).to be_valid
    end

    it "rejects a date in the future" do
      expense = build(:expense, date: Date.current + 1)

      expect(expense).not_to be_valid
      expect(expense.errors[:date]).to include("cannot be in the future")
    end
  end

  describe ".recent_first" do
    it "orders by the expense date, not the date the row was created" do
      older_expense_added_today = Expense.create!(
        description: "March lunch",
        amount: 10.00,
        category: category,
        date: Date.new(2026, 3, 1),
        created_at: Time.utc(2026, 8, 1, 12, 0, 0)
      )
      newer_expense_added_earlier = Expense.create!(
        description: "August lunch",
        amount: 20.00,
        category: category,
        date: Date.new(2026, 8, 1),
        created_at: Time.utc(2026, 3, 1, 12, 0, 0)
      )

      expect(Expense.recent_first.to_a).to eq([ newer_expense_added_earlier, older_expense_added_today ])
    end

    it "puts the most recently created expense first when two share a date" do
      same_date = Date.new(2026, 8, 1)
      first_added = Expense.create!(
        description: "Breakfast",
        amount: 10.00,
        category: category,
        date: same_date,
        created_at: Time.utc(2026, 8, 1, 9, 0, 0)
      )
      last_added = Expense.create!(
        description: "Dinner",
        amount: 20.00,
        category: category,
        date: same_date,
        created_at: Time.utc(2026, 8, 1, 21, 0, 0)
      )

      expect(Expense.recent_first.to_a).to eq([ last_added, first_added ])
    end
  end

  describe ".for_month" do
    it "includes an expense dated in the month even if it was recorded later" do
      expense = Expense.create!(
        description: "March lunch recorded in August",
        amount: 10.00,
        category: category,
        date: Date.new(2026, 3, 15),
        created_at: Time.utc(2026, 8, 1, 12, 0, 0)
      )

      expect(Expense.for_month(2026, 3)).to include(expense)
    end

    it "excludes an expense dated outside the month even if it was recorded during it" do
      expense = Expense.create!(
        description: "August lunch recorded in March",
        amount: 10.00,
        category: category,
        date: Date.new(2026, 8, 1),
        created_at: Time.utc(2026, 3, 1, 12, 0, 0)
      )

      expect(Expense.for_month(2026, 3)).not_to include(expense)
    end

    it "includes expenses on the first and last day of the month" do
      first_day = Expense.create!(
        description: "First",
        amount: 10.00,
        category: category,
        date: Date.new(2026, 2, 1)
      )
      last_day = Expense.create!(
        description: "Last",
        amount: 10.00,
        category: category,
        date: Date.new(2026, 2, 28)
      )

      expect(Expense.for_month(2026, 2)).to contain_exactly(first_day, last_day)
    end
  end
end
