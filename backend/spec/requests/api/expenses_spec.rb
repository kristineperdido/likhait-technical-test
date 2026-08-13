require 'rails_helper'

RSpec.describe "Api::Expenses", type: :request do
  let!(:food_category) { Category.create!(name: "Food") }
  let!(:transport_category) { Category.create!(name: "Transport") }

  describe "GET /api/expenses" do
  let!(:expense1) { Expense.create!(description: "Lunch", amount: 100.00, category: food_category, date: Date.today) }
  let!(:expense2) { Expense.create!(description: "Taxi", amount: 50.00, category: transport_category, date: Date.today) }

    it "returns all expenses with category information" do
      get "/api/expenses"

      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json.length).to eq(2)
    end

    # Renamed from "returns expenses in descending order by created_at". Both of
    # these share a date, so what it actually checks is the tiebreaker.
    it "returns the most recently added first when two expenses share a date" do
      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.first["id"]).to eq(expense2.id)
      expect(json.last["id"]).to eq(expense1.id)
    end
  end

  describe "GET /api/expenses ordering by expense date" do
    let!(:older_expense_added_today) do
      Expense.create!(description: "March lunch", amount: 10.00, category: food_category,
                      date: Date.new(2026, 3, 1), created_at: Time.utc(2026, 8, 1, 12, 0, 0))
    end
    let!(:newer_expense_added_earlier) do
      Expense.create!(description: "August lunch", amount: 20.00, category: food_category,
                      date: Date.new(2026, 8, 1), created_at: Time.utc(2026, 3, 1, 12, 0, 0))
    end

    it "sorts by the expense date rather than when the row was created" do
      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.map { |e| e["id"] }).to eq([ newer_expense_added_earlier.id, older_expense_added_today.id ])
    end
  end

  describe "GET /api/expenses filtered by month" do
    let!(:dated_in_march) do
      Expense.create!(description: "March lunch recorded in August", amount: 10.00, category: food_category,
                      date: Date.new(2026, 3, 15), created_at: Time.utc(2026, 8, 1, 12, 0, 0))
    end
    let!(:dated_in_august) do
      Expense.create!(description: "August lunch recorded in March", amount: 20.00, category: food_category,
                      date: Date.new(2026, 8, 1), created_at: Time.utc(2026, 3, 1, 12, 0, 0))
    end

    it "returns expenses dated in the requested month" do
      get "/api/expenses", params: { year: 2026, month: 3 }

      json = JSON.parse(response.body)
      expect(json.map { |e| e["id"] }).to eq([ dated_in_march.id ])
    end

    it "returns an error instead of crashing when the month is not a real month" do
      get "/api/expenses", params: { year: 2026, month: 13 }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)["errors"]).to be_present
    end

    it "ignores the filter when only one of year and month is given" do
      get "/api/expenses", params: { year: 2026 }

      json = JSON.parse(response.body)
      expect(json.length).to eq(2)
    end
  end

  describe "POST /api/expenses" do
    context "with valid parameters" do
      let(:valid_params) do
        {
          expense: {
            description: "Team Lunch",
            amount: 150.50,
            category_id: food_category.id,
            date: Date.today
          }
        }
      end

      it "creates a new expense" do
        expect {
          post "/api/expenses", params: valid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["description"]).to eq("Team Lunch")
        # The controller renders amount.to_f, which serialises as a JSON
        # number. This expected the string "150.5" and had never passed.
        expect(json["amount"]).to eq(150.5)
      end

      it "accepts an expense dated today" do
        params = valid_params.deep_merge(expense: { date: Date.current })

        expect {
          post "/api/expenses", params: params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end

    context "with a future date" do
      it "rejects it and says why" do
        params = {
          expense: {
            description: "Next week's lunch",
            amount: 10.00,
            category_id: food_category.id,
            date: Date.current + 1
          }
        }

        expect {
          post "/api/expenses", params: params, as: :json
        }.not_to change(Expense, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]).to include("Date cannot be in the future")
      end
    end

    context "with invalid parameters" do
      it "with negative amounts" do
        invalid_params = {
          expense: {
            description: "Invalid expense",
            amount: -100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "with empty descriptions" do
        invalid_params = {
          expense: {
            description: "",
            amount: 100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end
  end
end
