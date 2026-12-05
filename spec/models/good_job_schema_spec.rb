# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Banco do GoodJob' do
  it 'carrega a coluna de duração usada pelo executor de tarefas' do
    expect(GoodJob::Execution.columns_hash.fetch('duration').sql_type).to eq('interval')
  end
end
