-- ============================================================================
-- 诊疗项目 ↔ 检验项目 对照结果
-- 数据源：html/data/item.db
--
-- 字段来源：
--   序号         → ROW_NUMBER() 生成
--   诊疗项目编码 → lab_item.item_code
--   诊疗项目名称 → lab_item.item_name
--   实验室名称   → apply_form.apply_form_name（经 lab_item.apply_form_code 关联）
--   检验项目     → lis_test_item.chinese_name
--
-- 关联链路：
--   lab_item.apply_form_code        → apply_form.apply_form_code
--   lab_item.item_code              → lis_charge_item.his_id
--   lis_charge_item.charge_item_id  → lis_charge_item_list.charge_item_id
--   lis_charge_item_list.test_item_id → lis_test_item.test_item_id
--
-- 去重说明：同一个收费项目可能同时挂在多个检验分组（lis_charge_item_list.group_id）
--   下，直接关联会让同一个检验项目重复出现（原始结果 1050 行 / 去重后 1025 行），
--   因此按 (诊疗项目, 检验项目) 去重，排序沿用该检验项目在分组中的最小序号。
-- ============================================================================

-- 查询一：明细（一行一个检验项目，共 1025 行，覆盖 402 个诊疗项目）
WITH pair AS (
    SELECT
        li.item_code,
        li.item_name,
        af.apply_form_name,
        af.sort_order       AS form_sort,
        li.sort_no,
        lti.test_item_id,
        lti.chinese_name,
        MIN(lcl.item_sort)  AS item_sort
    FROM lab_item             AS li
    JOIN apply_form           AS af  ON af.apply_form_code = li.apply_form_code
    JOIN lis_charge_item      AS lc  ON lc.his_id          = li.item_code
    JOIN lis_charge_item_list AS lcl ON lcl.charge_item_id = lc.charge_item_id
    JOIN lis_test_item        AS lti ON lti.test_item_id   = lcl.test_item_id
    WHERE lti.chinese_name IS NOT NULL AND lti.chinese_name <> ''
    GROUP BY li.item_code, lti.test_item_id
)
SELECT
    ROW_NUMBER() OVER (
        ORDER BY form_sort, sort_no, item_code, item_sort, test_item_id
    )                       AS 序号,
    item_code               AS 诊疗项目编码,
    item_name               AS 诊疗项目名称,
    apply_form_name         AS 实验室名称,
    chinese_name            AS 检验项目
FROM pair
ORDER BY form_sort, sort_no, item_code, item_sort, test_item_id;

-- 查询二：按诊疗项目汇总（一行一个诊疗项目，共 441 行，检验项目以「、」拼接）
-- 需要 SQLite 3.44+（GROUP_CONCAT 支持 ORDER BY），本机为 3.50
WITH pair AS (
    SELECT
        li.item_code,
        li.item_name,
        af.apply_form_name,
        af.sort_order       AS form_sort,
        li.sort_no,
        lti.test_item_id,
        lti.chinese_name,
        MIN(lcl.item_sort)  AS item_sort
    FROM lab_item             AS li
    JOIN apply_form           AS af  ON af.apply_form_code = li.apply_form_code
    JOIN lis_charge_item      AS lc  ON lc.his_id          = li.item_code
    JOIN lis_charge_item_list AS lcl ON lcl.charge_item_id = lc.charge_item_id
    JOIN lis_test_item        AS lti ON lti.test_item_id   = lcl.test_item_id
    WHERE lti.chinese_name IS NOT NULL AND lti.chinese_name <> ''
    GROUP BY li.item_code, lti.test_item_id
),
agg AS (
    SELECT
        item_code,
        GROUP_CONCAT(chinese_name, '、' ORDER BY item_sort, test_item_id) AS 检验项目,
        COUNT(*)                                                          AS 检验项目数
    FROM pair
    GROUP BY item_code
)
SELECT
    ROW_NUMBER() OVER (ORDER BY af.sort_order, li.sort_no, li.item_code) AS 序号,
    li.item_code        AS 诊疗项目编码,
    li.item_name        AS 诊疗项目名称,
    af.apply_form_name  AS 实验室名称,
    COALESCE(agg.检验项目, '（无）') AS 检验项目,
    COALESCE(agg.检验项目数, 0)      AS 检验项目数
FROM lab_item     AS li
JOIN apply_form   AS af ON af.apply_form_code = li.apply_form_code
LEFT JOIN agg          ON agg.item_code      = li.item_code
ORDER BY af.sort_order, li.sort_no, li.item_code;
