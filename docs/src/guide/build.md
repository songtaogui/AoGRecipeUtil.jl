# Build a recipe

Start with an ordinary Makie recipe, then add the small AoG adapter below.

```julia
Makie.@recipe OffsetDots (x, y) begin
    color = :steelblue
    markersize = 8
    offset = 0.0
    visible = true
end

Makie.convert_arguments(::Type{<:OffsetDots}, x::AbstractVector, y::AbstractVector) = (x, y)

function Makie.plot!(plot::OffsetDots)
    Makie.map!(plot, [:x, :offset], :shifted_x) do x, offset
        x .+ offset
    end
    Makie.scatter!(plot, plot.shifted_x, plot.y;
        color=plot.color, markersize=plot.markersize, visible=plot.visible)
end
```

Declare its AoG behavior:

```julia
recipe_contract(::Type{<:OffsetDots}) = RecipeContract(
    inputs=(InputRole(:x; kind=:coordinate), InputRole(:y)),
    aesthetics=Dict(1 => :x, 2 => :y, :color => :color, :markersize => :markersize),
    legend=Makie.Scatter, updates=(:style, :values, :length))

AoG.aesthetic_mapping(::Type{OffsetDots}, ::AoG.Normal, ::AoG.Normal) = recipe_aesthetics(OffsetDots)
AoG.mandatory_attributes(::Type{OffsetDots}) = recipe_defaults(OffsetDots)
AoG.mergeable(::Type{OffsetDots}, primary) = recipe_mergeable(OffsetDots)
AoG.legend_elements(::Type{OffsetDots}, attributes, scales::AoG.MixedArguments) = recipe_legend(OffsetDots, attributes, scales)
```

## Reuse child attributes

Use `body_attributes(Makie.Scatter; exclude=...)...` in the parent recipe and
`body_options(plot, Makie.Scatter; rename=(; color=:dot_color))` when drawing a
child. Forwarded values remain reactive. This avoids manually copying every
Makie style attribute and makes `subvisual` updates behave as users expect.

## Align categories and name layers

Use `CategoryDomain` when direct overlays need identical category positions.
Use `named_layer(:points)` when an AoG composition should expose a stable name
to `subvisual`. See the API reference for validation and edge-case behavior.
