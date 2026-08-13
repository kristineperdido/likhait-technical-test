FactoryBot.define do
  factory :expense do
    description { "Lunch" }
    amount { 9.99 }
    date { Date.current }
    # payer_name used to be here. That column is not in the schema, it came from
    # the old table definitions in db/init.sql. category was nil, which cannot
    # work because the association is required.
    category
  end
end
