use std::time::Duration;

use rust_playbook_reference_domain::delivery::{
    Cents, Courier, Delivery, Grams, Methods, Offer, Pickup, Post,
};

/// A shop with a courier at 2.00 per started kilogram, a pickup point at
/// 3.50 and the post at 2.50 for parcels up to 2 kg.
fn shop() -> Methods {
    Methods::new(vec![
        Box::new(Courier::new(Cents::new(200))),
        Box::new(Pickup::new(Cents::new(350))),
        Box::new(Post::new(Cents::new(250), Grams::new(2_000))),
    ])
}

#[test]
fn light_parcel_goes_by_courier() {
    let sut = shop();

    let offer = sut.cheapest(Grams::new(800));

    assert_eq!(
        offer,
        Some(Offer {
            price: Cents::new(200),
            transit: Duration::from_hours(24),
        })
    );
}

#[test]
fn parcel_over_the_post_limit_goes_to_the_pickup_point() {
    let sut = shop();

    let offer = sut.cheapest(Grams::new(3_000));

    assert_eq!(
        offer,
        Some(Offer {
            price: Cents::new(350),
            transit: Duration::from_hours(72),
        })
    );
}

#[test]
fn courier_charges_every_started_kilogram() {
    let sut = Courier::new(Cents::new(200));

    let price = sut.price(Grams::new(1_001));

    assert_eq!(price, Some(Cents::new(400)));
}

#[test]
fn shop_without_a_method_for_the_parcel_has_no_offer() {
    let sut = Methods::new(vec![Box::new(Post::new(
        Cents::new(250),
        Grams::new(2_000),
    ))]);

    let offer = sut.cheapest(Grams::new(2_001));

    assert_eq!(offer, None);
}
