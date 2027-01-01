# Lines that wait for the owner

These lists are kept by hand, so nobody changes them without the owner. The lines below were tried: with them the tests named here pass.
Write them with `git apply docs/GUARD-LINES.patch`, after the owner agreed.

- `storefront_cache_inventory_test`: two controllers and one kept value of the address form and of the plans under a price.
- `customer_v1_answer_shapes_test`: `place_id` of a saved address, which the recorded world does not have.
