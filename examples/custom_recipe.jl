module CustomAoGRecipeExample

using AoGRecipeUtil
import Makie
import AlgebraOfGraphics as AoG

Makie.@recipe OffsetDots (positions, responses) begin
    color = :steelblue
    markersize = 8
    offset = 0.0
    visible = true
end

Makie.convert_arguments(::Type{<:OffsetDots}, positions::AbstractVector, responses::AbstractVector) = (positions, responses)

function Makie.plot!(plot::OffsetDots)
    Makie.map!(plot, [:positions, :offset], :shifted_positions) do positions, offset
        positions .+ offset
    end
    Makie.scatter!(plot, plot.shifted_positions, plot.responses;
        color=plot.color, markersize=plot.markersize, visible=plot.visible)
    return plot
end

AoGRecipeUtil.recipe_contract(::Type{<:OffsetDots}) = RecipeContract(
    inputs=(InputRole(:positions; kind=:coordinate), InputRole(:responses)),
    aesthetics=Dict(1 => :x, 2 => :y, :color => :color, :markersize => :markersize),
    legend=Makie.Scatter, updates=(:style, :values, :length))

AoG.aesthetic_mapping(::Type{OffsetDots}, ::AoG.Normal, ::AoG.Normal) = recipe_aesthetics(OffsetDots)
AoG.mandatory_attributes(::Type{OffsetDots}) = recipe_defaults(OffsetDots)
AoG.mergeable(::Type{OffsetDots}, primary) = recipe_mergeable(OffsetDots)
AoG.legend_elements(::Type{OffsetDots}, attributes, scales::AoG.MixedArguments) = recipe_legend(OffsetDots, attributes, scales)

export OffsetDots, offsetdots, offsetdots!

end
