---
name: rust-domain-modeling
description: Use when designing or changing Rust domain types, constructors, state transitions, validation boundaries, or generic contracts.
---

# Rust domain modeling

Моделируй домен так, чтобы важные недопустимые состояния нельзя было собрать,
но не переноси в типы динамические факты и не усложняй модель без конкретной
гарантии.

## Как работать

1. Отдели сырой вход и transport DTO от доверенных доменных значений.
2. Назови инварианты и момент, в который каждый из них становится известен.
3. Выбери самый простой тип, делающий нужную ошибку невыразимой.
4. Закрой обходные пути: приватные поля, один путь создания, методы,
   сохраняющие инвариант.
5. Проверь исключение из карточки: сложный тип должен окупаться реальной
   гарантией.

## Что читать

- Для newtype, `Parse, don't validate`, `Option`, `NonZero*`, диапазонов,
  единиц, коллекций и секретов прочитай
  [references/value-types.md](references/value-types.md).
- Для `struct`/`enum`, поведения сущностей, стандартных traits и typestate
  прочитай [references/entities-and-states.md](references/entities-and-states.md).
- Для собственных traits, associated types, const generics и выбора вида
  диспетчеризации прочитай
  [references/contracts.md](references/contracts.md).
- Для phantom types, HList, compile-time proof и event sourcing прочитай
  [references/advanced-composition.md](references/advanced-composition.md).

Не загружай advanced-reference для обычной доменной модели: эти приёмы имеют
высокую цену сложности и нужны только при совпадении наблюдаемых триггеров.

Полные статьи — дополнительный фон, а не обязательная инструкция. Читай
[часть 1](references/articles/01-foundations.md), когда карточек по форме данных
и состояниям недостаточно; [часть 2](references/articles/02-contracts.md) — при
проектировании generic contracts; [часть 3](references/articles/03-validator.md)
— только для сложной compile-time validator chain. Части 4–5 намеренно не
включены: они описывают nightly и ещё недоступные возможности языка.
