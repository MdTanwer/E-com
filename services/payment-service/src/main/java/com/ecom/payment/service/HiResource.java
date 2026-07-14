package com.ecom.payment.service;

import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;

@Path("/api/hi")
public class HiResource {

    @GET
    @Produces(MediaType.TEXT_PLAIN)
    public String hi() {
        return "hi i am payment-service";
    }
}
