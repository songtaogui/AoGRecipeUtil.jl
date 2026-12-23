"""Small, explicit development helpers for native Makie and AlgebraOfGraphics recipes."""
module AoGRecipeUtil

import Makie
import AlgebraOfGraphics as AoG

include("contracts.jl")
include("domains.jl")
include("attributes.jl")
include("layers.jl")

export InputRole, RecipeContract, recipe_contract, validate_recipe, describe_recipe
export recipe_aesthetics, recipe_defaults, recipe_mergeable, recipe_legend
export CategoryDomain, category_positions, category_ticks
export body_attributes, body_options, named_layer

end
