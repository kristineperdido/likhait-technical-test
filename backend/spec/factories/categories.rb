FactoryBot.define do
  factory :category do
    # The name column has a unique index, so a fixed name means the factory can
    # only ever build one category.
    sequence(:name) { |n| "Category #{n}" }
  end
end
