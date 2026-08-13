require 'rails_helper'

RSpec.describe Category, type: :model do
  describe "the factory" do
    it "builds more than one category without colliding on the name" do
      expect { create_list(:category, 2) }.not_to raise_error
    end
  end
end
