select h.item_code, h.item_name, l.charge_item_id, l.chinese_name from lab_item h join lis_charge_item l on h.item_code = l.his_id where h.item_name <> l.chinese_name;

select a.apply_form_name, h.item_code, h.item_name, h.sample, h.remark, h.sort_no from lab_item h join apply_form a where h.apply_form_code = a.apply_form_code order by a.sort_order, h.sort_no;

select a.apply_form_name 申请单, h.item_code 项目编码, h.item_name 项目名称, h.sample 标本类型, h.remark 备注, h.sort_no 排序号 from lab_item h join apply_form a where h.apply_form_code = a.apply_form_code;