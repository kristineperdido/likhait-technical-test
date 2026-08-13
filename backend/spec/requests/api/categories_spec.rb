require 'rails_helper'

RSpec.describe "Api::Categories", type: :request do
  describe "GET /api/categories" do
    let!(:food) { Category.create!(name: "Food") }
    let!(:transport) { Category.create!(name: "Transport") }
    let!(:supplies) { Category.create!(name: "Supplies") }

    it "returns all categories" do
      get "/api/categories"

      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json.length).to eq(3)
      expect(json.map { |c| c["name"] }).to include("Food", "Transport", "Supplies")
    end

    it "returns categories in alphabetical order" do
      get "/api/categories"

      json = JSON.parse(response.body)
      expect(json.map { |c| c["name"] }).to eq([ "Food", "Supplies", "Transport" ])
    end
  end

  describe "POST /api/categories" do
    context "with a valid name" do
      it "creates the category" do
        expect {
          post "/api/categories", params: { category: { name: "Travel" } }, as: :json
        }.to change(Category, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["name"]).to eq("Travel")
      end
    end

    context "with an invalid name" do
      it "rejects a blank name" do
        expect {
          post "/api/categories", params: { category: { name: "" } }, as: :json
        }.not_to change(Category, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]).to include("Name can't be blank")
      end

      it "rejects a name that already exists" do
        Category.create!(name: "Travel")

        expect {
          post "/api/categories", params: { category: { name: "Travel" } }, as: :json
        }.not_to change(Category, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]).to include("Name has already been taken")
      end

      # Without the model validation this would reach the unique index and come
      # back as a 500, since the index collation is case insensitive.
      it "rejects a name that already exists in a different case" do
        Category.create!(name: "Travel")

        expect {
          post "/api/categories", params: { category: { name: "travel" } }, as: :json
        }.not_to change(Category, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
