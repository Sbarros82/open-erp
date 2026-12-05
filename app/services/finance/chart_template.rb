# frozen_string_literal: true

module Finance
  # Plano de contas padrao para clinicas (procedimentos, diagnostico e estetica).
  # Cada item: [codigo, nome, tipo, analitica?]
  class ChartTemplate
    ACCOUNTS = [
      ['1', 'ATIVO', 'asset', false],
      ['1.1', 'Ativo circulante', 'asset', false],
      ['1.1.01', 'Caixa geral', 'asset', true],
      ['1.1.02', 'Bancos conta movimento', 'asset', false],
      ['1.1.03', 'Aplicações financeiras', 'asset', true],
      ['1.1.04', 'Clientes a receber - particulares', 'asset', true],
      ['1.1.05', 'Convênios a receber', 'asset', true],
      ['1.1.06', 'Cartões a receber - operadoras', 'asset', true],
      ['1.1.07', 'Adiantamentos a fornecedores', 'asset', true],
      ['1.1.08', 'Estoque de materiais e medicamentos', 'asset', true],
      ['1.2', 'Ativo não circulante', 'asset', false],
      ['1.2.01', 'Equipamentos médicos', 'asset', true],
      ['1.2.02', 'Móveis e utensílios', 'asset', true],
      ['1.2.03', 'Computadores e periféricos', 'asset', true],
      ['1.2.04', '(-) Depreciação acumulada', 'asset', true],

      ['2', 'PASSIVO', 'liability', false],
      ['2.1', 'Passivo circulante', 'liability', false],
      ['2.1.01', 'Fornecedores a pagar', 'liability', true],
      ['2.1.02', 'Salários e encargos a pagar', 'liability', true],
      ['2.1.03', 'Impostos e contribuições a recolher', 'liability', true],
      ['2.1.04', 'Repasses médicos a pagar', 'liability', true],
      ['2.1.05', 'Empréstimos e financiamentos', 'liability', true],
      ['2.1.06', 'Pacotes e adiantamentos de clientes', 'liability', true],
      ['2.1.07', 'Outras contas a pagar', 'liability', true],

      ['3', 'PATRIMÔNIO LÍQUIDO', 'equity', false],
      ['3.1', 'Capital social', 'equity', true],
      ['3.2', 'Lucros ou prejuízos acumulados', 'equity', true],

      ['4', 'RECEITAS', 'revenue', false],
      ['4.1', 'Receita de serviços', 'revenue', false],
      ['4.1.01', 'Consultas e procedimentos particulares', 'revenue', true],
      ['4.1.02', 'Procedimentos - convênios', 'revenue', true],
      ['4.1.03', 'Exames e diagnósticos', 'revenue', true],
      ['4.1.04', 'Procedimentos estéticos', 'revenue', true],
      ['4.1.05', 'Pacotes e assinaturas', 'revenue', true],
      ['4.1.06', 'Cursos e treinamentos', 'revenue', true],
      ['4.1.07', 'Venda de produtos', 'revenue', true],
      ['4.2', 'Outras receitas', 'revenue', false],
      ['4.2.01', 'Receitas financeiras', 'revenue', true],
      ['4.2.02', 'Outras receitas operacionais', 'revenue', true],

      ['5', 'CUSTOS E DESPESAS', 'expense', false],
      ['5.1', 'Deduções da receita', 'expense', false],
      ['5.1.01', 'ISS', 'expense', true],
      ['5.1.02', 'PIS e COFINS', 'expense', true],
      ['5.1.03', 'Glosas de convênios', 'expense', true],
      ['5.2', 'Custos dos serviços', 'expense', false],
      ['5.2.01', 'Materiais e medicamentos', 'expense', true],
      ['5.2.02', 'Repasses médicos', 'expense', true],
      ['5.2.03', 'Laboratórios e exames terceirizados', 'expense', true],
      ['5.3', 'Despesas com pessoal', 'expense', false],
      ['5.3.01', 'Salários', 'expense', true],
      ['5.3.02', 'Encargos sociais', 'expense', true],
      ['5.3.03', 'Benefícios', 'expense', true],
      ['5.4', 'Despesas administrativas', 'expense', false],
      ['5.4.01', 'Aluguel e condomínio', 'expense', true],
      ['5.4.02', 'Energia e água', 'expense', true],
      ['5.4.03', 'Telefone e internet', 'expense', true],
      ['5.4.04', 'Sistemas e softwares', 'expense', true],
      ['5.4.05', 'Manutenção de equipamentos', 'expense', true],
      ['5.4.06', 'Marketing e publicidade', 'expense', true],
      ['5.4.07', 'Serviços contábeis e jurídicos', 'expense', true],
      ['5.4.08', 'Material de escritório e limpeza', 'expense', true],
      ['5.5', 'Despesas financeiras', 'expense', false],
      ['5.5.01', 'Tarifas bancárias', 'expense', true],
      ['5.5.02', 'Taxas de cartão', 'expense', true],
      ['5.5.03', 'Juros e multas pagos', 'expense', true],
      ['5.6', 'Impostos sobre o lucro', 'expense', false],
      ['5.6.01', 'IRPJ e CSLL', 'expense', true]
    ].freeze

    COST_CENTERS = [
      %w[01 Administrativo],
      %w[02 Procedimentos],
      %w[03 Estética]
    ].freeze

    # Instala o plano no tenant atual. Nao altera contas que ja existem (mesmo codigo).
    def self.install!
      created = 0
      ChartAccount.transaction do
        by_code = ChartAccount.all.index_by(&:code)
        ACCOUNTS.each do |code, name, kind, analytic|
          next if by_code[code]

          parent_code = code.include?('.') ? code.split('.')[0..-2].join('.') : nil
          by_code[code] = ChartAccount.create!(code: code, name: name, kind: kind, analytic: analytic,
                                               parent: parent_code && by_code[parent_code])
          created += 1
        end
        COST_CENTERS.each { |code, name| CostCenter.find_or_create_by!(code: code) { |cc| cc.name = name } }
      end
      created
    end
  end
end
