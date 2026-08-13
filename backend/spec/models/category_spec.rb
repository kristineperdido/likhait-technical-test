require 'rails_helper'

RSpec.describe Category, type: :model do
  describe "the factory" do
    it "builds more than one category without colliding on the name" do
      expect { create_list(:category, 2) }.not_to raise_error
    end
  end

  describe "name" do
    it "is required" do
      category = Category.new(name: nil)

      expect(category).not_to be_valid
      expect(category.errors[:name]).to include("can't be blank")
    end

    it "is not allowed to be blank" do
      category = Category.new(name: "   ")

      expect(category).not_to be_valid
    end

    it "must be unique" do
      Category.create!(name: "Food")
      duplicate = Category.new(name: "Food")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include("has already been taken")
    end

    # The unique index uses a _ci collation, so MySQL rejects this too. Without
    # a case insensitive check here the model would let it through and the
    # database would raise, which the API returns as a 500 instead of a 422.
    it "must be unique regardless of case" do
      Category.create!(name: "Food")
      duplicate = Category.new(name: "food")

      expect(duplicate).not_to be_valid
    end

    it "ignores surrounding whitespace when checking for duplicates" do
      Category.create!(name: "Food")
      duplicate = Category.new(name: "  Food  ")

      expect(duplicate).not_to be_valid
    end

    it "is stored without surrounding whitespace" do
      category = Category.create!(name: "  Food  ")

      expect(category.name).to eq("Food")
    end

    it "fits the 100 character column" do
      category = Category.new(name: "a" * 101)

      expect(category).not_to be_valid
      expect(category.errors[:name]).to include("is too long (maximum is 100 characters)")
    end
  end
end
