# frozen_string_literal: true

module Finance
  # Base dos controllers financeiros: periodo padrao (mes atual) e helpers comuns.
  class BaseController < ApplicationController
    include Pagy::Backend

    helper_method :period_from, :period_to

    private

    def period_from
      @period_from ||= parse_date(params[:from]) || Date.current.beginning_of_month
    end

    def period_to
      @period_to ||= parse_date(params[:to]) || Date.current.end_of_month
    end

    def parse_date(value)
      Date.parse(value) if value.present?
    rescue ArgumentError
      nil
    end

    def csv_filename(name)
      "#{name}-#{period_from.strftime('%Y%m%d')}-#{period_to.strftime('%Y%m%d')}.csv"
    end
  end
end
