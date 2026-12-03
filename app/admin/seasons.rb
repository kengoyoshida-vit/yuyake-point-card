ActiveAdmin.register Season do
  permit_params :name, :starts_on, :ends_on

  filter :name_cont, label: "名前"
  filter :starts_on
  filter :ends_on

  index do
    selectable_column
    id_column
    column :name
    column :starts_on
    column :ends_on
    column("ランク数") { |season| season.ranks.size }
    actions
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :name, hint: "例: 2026年1〜3月"
      f.input :starts_on, as: :datepicker, hint: "この日を含みます"
      f.input :ends_on, as: :datepicker, hint: "この日を含みます。他のシーズンと期間が重ならないようにしてください"
    end
    f.actions
  end
end
