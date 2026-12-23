```@raw html
---
layout: home

hero:
  name: "AoGRecipeUtil.jl"
  text: "A small Makie recipes toolkit that compose with AlgebraOfGraphics (AoG). "
  tagline:
  image:
    src: /logo.svg
    alt: AoGRecipeUtil

  actions:
  - theme: brand
    text: Guide
    link: /guide/why.md
  - theme: alt
    text: Build recipe
    link: /guide/build.md
---
```

## Installation

```julia
using Pkg
Pkg.add("AoGRecipeUtil")
```

# AoGRecipeUtil.jl

`AoGRecipeUtil` is a small, opt-in toolkit for authors of native Makie recipes
that should compose naturally with AlgebraOfGraphics (AoG). It provides a
declarative contract for inputs, aesthetics, defaults, grouping and legends,
plus reusable validation, reactive attribute forwarding, category alignment,
and named AoG layers.

It does not replace Makie recipes or AoG's layer algebra. You still own the
geometry and data interpretation; the toolkit removes repetitive adapter code.

## The shortest path

```julia
using AoGRecipeUtil
import AlgebraOfGraphics as AoG

recipe_contract(::Type{<:MyRecipe}) = RecipeContract(
    inputs=(InputRole(:x; kind=:coordinate), InputRole(:y)),
    aesthetics=Dict(1 => :x, 2 => :y, :color => :color),
    legend=Makie.Scatter)

AoG.aesthetic_mapping(::Type{MyRecipe}, ::AoG.Normal, ::AoG.Normal) =
    recipe_aesthetics(MyRecipe)
```

Continue with [Why AoGRecipeUtil?](guide/why.md) or [Build a recipe](guide/build.md).
