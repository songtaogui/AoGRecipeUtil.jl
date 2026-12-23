# Why AoGRecipeUtil?

## What native development requires

A Makie recipe describes attributes and draws plots. To make the same recipe
an AoG visual, its author must additionally maintain positional aesthetic
mappings, mandatory defaults, mergeability, legend construction, input checks,
and the forwarding of child-plot attributes. These are separate extension
methods, so omissions often appear only when users facet, map color, apply
`subvisual`, update data, or render a legend.

Without this toolkit, the adapter is repetitive:

```julia
AoG.aesthetic_mapping(::Type{MyRecipe}, ::AoG.Normal, ::AoG.Normal) =
    AoG.dictionary([1 => AoG.AesX, 2 => AoG.AesY, :color => AoG.AesColor])
AoG.mandatory_attributes(::Type{MyRecipe}) = AoG.dictionary([:orientation => :vertical])
AoG.mergeable(::Type{MyRecipe}, primary) = true
AoG.legend_elements(::Type{MyRecipe}, attributes, scales) =
    AoG.legend_elements(Makie.Scatter, attributes, scales)
```

The code is not difficult, but every recipe author must make the same decisions
and keep several representations synchronized.

## The toolkit approach

Declare the decisions once:

```julia
recipe_contract(::Type{<:MyRecipe}) = RecipeContract(
    inputs=(InputRole(:x; kind=:coordinate), InputRole(:y)),
    aesthetics=Dict(1 => :x, 2 => :y, :color => :color),
    defaults=(; orientation=:vertical),
    partition=:panel,
    legend=Makie.Scatter,
    updates=(:style, :values, :length))

AoG.aesthetic_mapping(::Type{MyRecipe}, ::AoG.Normal, ::AoG.Normal) = recipe_aesthetics(MyRecipe)
AoG.mandatory_attributes(::Type{MyRecipe}) = recipe_defaults(MyRecipe)
AoG.mergeable(::Type{MyRecipe}, primary) = recipe_mergeable(MyRecipe)
AoG.legend_elements(::Type{MyRecipe}, attributes, scales) = recipe_legend(MyRecipe, attributes, scales)
```

The result is explicit, inspectable, and consistent across a family of recipes.
`validate_recipe(MyRecipe, x, y)` catches common mistakes before AoG processes a
large layered figure. `describe_recipe` gives users a readable summary.

## What it does not do

The toolkit does not infer statistical designs, choose a geometry, filter data,
or hide AoG's composition model. It is most valuable when a project owns
multiple AoG-compatible recipes and wants one predictable adapter convention.
