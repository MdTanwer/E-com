package com.ecom.product.service;

import static io.restassured.RestAssured.given;
import static org.hamcrest.CoreMatchers.is;

import io.quarkus.test.junit.QuarkusTest;
import org.junit.jupiter.api.Test;

@QuarkusTest
class HiResourceTest {

    @Test
    void hiEndpointReturnsServiceIdentity() {
        given()
                .when().get("/api/hi")
                .then()
                .statusCode(200)
                .body(is("hi i am product-service"));
    }
}
