with source as (
    select * from {{ source('olist_raw', 'products') }}
),

renamed as (
    select
        product_id,
        lower(trim(product_category_name))         as product_category_name,
        -- the raw column names are misspelled ("lenght")
        cast(product_name_lenght as int64)         as product_name_length,
        cast(product_description_lenght as int64)  as product_description_length,
        cast(product_photos_qty as int64)          as product_photos_qty,
        product_weight_g,
        product_length_cm,
        product_height_cm,
        product_width_cm
    from source
)

select * from renamed
