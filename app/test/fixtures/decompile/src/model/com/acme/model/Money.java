package com.acme.model;

import java.math.BigDecimal;

/** Library class: referenced by the app jar, used as decompiler library context. */
public record Money(BigDecimal amount, String currency) {
    public Money plus(Money other) {
        return new Money(amount.add(other.amount), currency);
    }
}
