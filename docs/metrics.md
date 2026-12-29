# Metric Definitions

The official definition of every metric in this project. Models in `models/marts/` must calculate each metric exactly as it is described here. If a definition changes, update this file first.

## Items per order

- **Definition:** The number of product units the customer bought in one order.
- **Source:** `stg_order_items` (one row per item in an order).
- **Grain:** One value per `order_id`.
- **How to calculate:**

  ```sql
  select
      order_id,
      count(*) as item_count
  from {{ ref('stg_order_items') }}
  group by order_id
  ```

- **Notes:**
  - There is no quantity column. If a customer buys the same product 3 times, it appears as 3 separate rows, so `count(*)` already counts the quantity.
  - 775 of the 99,441 orders have no rows in `stg_order_items` (for example, some canceled orders), so they have no `item_count`. When joining to `stg_orders`, decide whether to show them as `0` or leave them out.
  - Largest order in the data: 21 items (`8272b63d03f5f79c56e9e4120aec44ef`).

## Total freight per order

- **Definition:** The total shipping cost of one order: the shipping of all its items added together.
- **Source:** `stg_order_items`, column `freight_value` (the shipping cost of one item).
- **Grain:** One value per `order_id`.
- **How to calculate:**

  ```sql
  select
      order_id,
      sum(freight_value) as total_freight
  from {{ ref('stg_order_items') }}
  group by order_id
  ```

- **Notes:**
  - `freight_value` is the shipping cost of **one item**, not of the whole order. Olist splits an order's shipping between its items based on each product's size and weight, so items in the same order can have different values. 2,030 of the 9,803 orders with more than one item have different freight values per item.
  - Because each unit is its own row, `sum(freight_value)` already covers quantity. Do **not** multiply by the item count, or the shipping will be counted twice.
  - Verified against the Olist documentation example: order `00143d0f86d6fbd9f9b38ab440ac16f5` has 3 items at 15.10 each, so total freight = 45.30.
  - 338 orders have a total freight of 0 (free shipping).
  - In 3,159 orders the shipping costs more than the products themselves (for example, an item priced 1.20 with 7.89 shipping). This is real data, not an error.
