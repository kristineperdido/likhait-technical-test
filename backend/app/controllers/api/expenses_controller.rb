class Api::ExpensesController < ApplicationController
  def index
    expenses = Expense.includes(:category).recent_first

    if params[:year].present? && params[:month].present?
      year = params[:year].to_i
      month = params[:month].to_i

      unless valid_month?(year, month)
        return render json: { errors: [ "year and month must be a valid calendar month" ] },
                      status: :unprocessable_entity
      end

      expenses = expenses.for_month(year, month)
    end

    render json: expenses.map { |expense| format_expense(expense) }
  end

  def create
    expense = Expense.new(expense_params)

    if expense.save
      render json: format_expense(expense), status: :created
    else
      render json: { errors: expense.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    expense = Expense.find(params[:id])

    if expense.update(expense_params)
      render json: format_expense(expense)
    else
      render json: { errors: expense.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    expense = Expense.find(params[:id])
    expense.destroy
    head :no_content
  end

  private

  # to_i turns anything it cannot parse into 0, so without this check a request
  # like ?month=13 or ?year=abc reaches Date.new and raises, which the API
  # returns as a 500.
  def valid_month?(year, month)
    year.positive? && month.between?(1, 12)
  end

  def expense_params
    params.require(:expense).permit(:description, :amount, :category_id, :date)
  end

  def format_expense(expense)
    {
      id: expense.id,
      description: expense.description,
      amount: expense.amount.to_f,
      category: expense.category.name,
      date: expense.date.to_s,
      created_at: expense.created_at,
      updated_at: expense.updated_at
    }
  end
end
