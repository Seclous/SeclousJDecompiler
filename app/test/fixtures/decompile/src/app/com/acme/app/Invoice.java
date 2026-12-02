package com.acme.app;

import com.acme.model.Money;
import java.util.ArrayList;
import java.util.List;

public class Invoice {
    private final List<Line> lines = new ArrayList<>();

    public void add(String text, Money price) {
        lines.add(new Line(text, price));
    }

    public Money total() {
        return lines.stream().map(Line::price).reduce(Money::plus).orElseThrow();
    }

    public Runnable printer() {
        return new Runnable() {
            @Override
            public void run() {
                lines.forEach(l -> System.out.println(l.text()));
            }
        };
    }

    record Line(String text, Money price) {}
}
