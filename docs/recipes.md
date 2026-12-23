# Develop a recipe

## 1. Draw with Makie

Start with a normal Makie `@recipe`, argument conversion and `Makie.plot!` method.
Keep geometry separate from data analysis. The executable
[`OffsetDots` example](../examples/custom_recipe.jl) shows every required method.

```julia
using AoGRecipeUtil
import Makie
import AlgebraOfGraphics as AoG

Makie.@recipe OffsetDots (positions, responses) begin
    color = :steelblue
    markersize = 8
    offset = 0.0
    visible = true
end

Makie.convert_arguments(::Type{<:OffsetDots}, positions::AbstractVector,
    responses::AbstractVector) = (positions, responses)

function Makie.plot!(plot::OffsetDots)
    Makie.map!(plot, [:positions, :offset], :shifted_positions) do positions, offset
        positions .+ offset
    end
    Makie.scatter!(plot, plot.shifted_positions, plot.responses;
        color=plot.color, markersize=plot.markersize, visible=plot.visible)
    return plot
end
```

Numeric input positions are coordinates. In the AoG path, AoG converts categorical
mapping values to positions. For direct categorical plotting, prepare positions
with `CategoryDomain` instead of adding strings to an offset.

## 2. Declare the adapter

```julia
AoGRecipeUtil.recipe_contract(::Type{<:OffsetDots}) = RecipeContract(
    inputs=(InputRole(:positions; kind=:coordinate), InputRole(:responses)),
    aesthetics=Dict(1 => :x, 2 => :y, :color => :color, :markersize => :markersize),
    partition=:preserve,
    legend=Makie.Scatter,
    updates=(:style, :values, :length))

AoG.aesthetic_mapping(::Type{OffsetDots}, ::AoG.Normal, ::AoG.Normal) =
    recipe_aesthetics(OffsetDots)
AoG.mandatory_attributes(::Type{OffsetDots}) = recipe_defaults(OffsetDots)
AoG.mergeable(::Type{OffsetDots}, primary) = recipe_mergeable(OffsetDots)
AoG.legend_elements(::Type{OffsetDots}, attributes, scales::AoG.MixedArguments) =
    recipe_legend(OffsetDots, attributes, scales)
```

All extensions target your own plot type. There is no fallback changing arbitrary
Makie plots. The contract centralizes decisions, but the four AoG methods remain
explicit so their signatures and dispatch are visible.

### Inputs and aesthetics

- `InputRole(:name)` defaults to `kind=:continuous` (finite real values).
- `:coordinate` accepts categorical values but rejects nonfinite numeric values.
- `:categorical`, `:identifier`, and `:raw` document the input role; validation
  rejects `missing` but does not coerce these inputs or infer their semantics.
- Supported aesthetic symbols: `:x`, `:y`, `:color`, `:markersize`, `:marker`,
  `:linestyle`, `:group`, `:dodge_x`, `:dodge_y`.
- Every positional input needs one aesthetic. Input roles do not create AoG
  scales; the `aesthetics` declaration does.

For orientation-dependent mappings, use a selector and declare its default:

```julia
RecipeContract(
    inputs=(InputRole(:category; kind=:coordinate), InputRole(:response)),
    aesthetics=Dict(
        1 => :orientation => (; vertical=:x, horizontal=:y),
        2 => :orientation => (; vertical=:y, horizontal=:x),
        :color => :color),
    defaults=(; orientation=:vertical),
    legend=Makie.Poly)
```

Your recipe must declare `orientation` and actually implement both geometries.

### Grouping and legends

`partition=:preserve` keeps AoG visual groups separate. `partition=:panel` permits
AoG to merge those groups inside a facet. Choose panel merging only when your
recipe needs all those observations together. Neither option determines a
statistical comparison family, and neither merges across facets.

`legend=Makie.Scatter` delegates legend construction to the native scatter legend.
Choose a native delegate matching your visual meaning. For a specialized legend,
implement AoG's legend method directly instead of delegating. `legend=nothing`
does not disable legends: calling `recipe_legend` without a delegate is an error.

## 3. Validate and test

```julia
validate_recipe(OffsetDots)
validate_recipe(OffsetDots, [1, 2], [3.0, 4.0])
println(describe_recipe(OffsetDots))
```

Validation checks attribute names, declared selectors, positional arity, aligned
vectors, missing values and finite numeric inputs. It does not run implicitly
inside your plot, verify every AoG method, or prove the declared update behavior.
`updates=(:style, :values, :length)` is documentation, not generated reactivity.

Tests should cover native plotting, mapped colors, legends, category reordering,
facets with missing groups, numerical updates, length changes and image output.
Include the plotting backend in your package's test dependencies, not necessarily
its runtime dependencies. AoG figure-wide structural updates may require rebuilding.

## Reuse native attributes

In a recipe block:

```julia
body_attributes(Makie.Scatter;
    exclude=(:color, :space, :model, :transformation))...
dot_color = :steelblue
visible = true
```

When drawing the child:

```julia
Makie.scatter!(plot, positions, responses;
    body_options(plot, Makie.Scatter;
        exclude=(:space, :model, :transformation),
        rename=(; color=:dot_color))...)
```

`rename` maps native attribute names to parent names. Forwarded values are reactive
nodes, not snapshots. Exclude any geometry or coordinate transforms owned by the
parent. `body_attributes` always excludes `visible`; declare it on the parent and
forward it. A rename does not create a missing parent attribute.

## Share category identity

```julia
domain = CategoryDomain(["control", "treated"];
    order=["treated", "control"])
category_positions(domain, ["control", "treated"]) # [2.0, 1.0]
category_ticks(domain) # ([1, 2], ["treated", "control"])
```

An explicit order may reserve unobserved categories, but must include all observed
keys and contain no duplicates. Unknown keys and missing/nonfinite keys are errors.
Do not mutate the domain's stored keys or indices after construction.

Use this for direct Makie overlays and multi-panel alignment. Do not independently
re-encode categories already resolved by AoG; use AoG's scales in that path.

## Name an AoG layer

```julia
spec = AoG.data((; position=[1, 2], response=[3, 4])) *
    AoG.mapping(:position, :response) * named_layer(:points) *
    AoG.visual(Makie.Scatter) * AoG.subvisual(:points, markersize=12)
AoG.draw(spec)
```

`named_layer` names a single processed layer, not internal Makie children.
Multiplication distributes over `layer_a + layer_b`; applying `subvisual(:a)` to
that sum can fail on `layer_b`. Style independent layers before adding them.
For a transformation that produces multiple labelled children, return native
AoG `ProcessedLayers` and let `subvisual` select among them. No extra container
or global layer registry is needed.

## Boundaries

The helpers do not own data filtering, statistical tests, color scale training,
collision avoidance, or panel layout. They do not infer pairings from colors.
Specialized raw-input paths may still require custom AoG adapter methods.
AoG/Makie API changes must be validated against the package's supported versions.
