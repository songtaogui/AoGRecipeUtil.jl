"""
    InputRole(name::Symbol; kind=:continuous)

Describe one positional input accepted by a Makie recipe. `name` is the
semantic role used in documentation and validation. `kind` may be
`:continuous`, `:categorical`, `:coordinate`, `:identifier`, or `:raw`.
The kind documents validation expectations; it does not create an AoG scale.
"""
struct InputRole
    name::Symbol
    kind::Symbol
    function InputRole(name::Symbol; kind=:continuous)
        kind in (:continuous, :categorical, :coordinate, :identifier, :raw) ||
            throw(ArgumentError("Unknown input kind: $kind."))
        new(name, kind)
    end
end

const AESTHETICS = Dict(
    :x => AoG.AesX, :y => AoG.AesY, :color => AoG.AesColor,
    :markersize => AoG.AesMarkerSize, :marker => AoG.AesMarker,
    :linestyle => AoG.AesLineStyle, :group => AoG.AesGroup,
    :dodge_x => AoG.AesDodgeX, :dodge_y => AoG.AesDodgeY,
)

"""
    RecipeContract(; inputs, aesthetics, defaults=(;), partition=:preserve,
        legend=nothing, updates=(:style,), notes="")

Declare the AoG-facing behavior of a native Makie recipe.

`inputs` is a tuple of `InputRole` values. `aesthetics` maps positional input
indices or recipe attribute names to AoG roles such as `:x`, `:y`, `:color`,
`:group`, `:dodge_x`, and `:dodge_y`. An attribute-dependent mapping can be
written as `:orientation => (; vertical=:x, horizontal=:y)`.

`defaults` supplies selector defaults, `partition` is `:preserve` or `:panel`,
`legend` names the native Makie plot used for legend construction, `updates`
documents supported reactive updates, and `notes` adds human-readable guidance.
"""
struct RecipeContract
    inputs::Tuple
    aesthetics::Dict{Union{Int,Symbol},Any}
    defaults::NamedTuple
    partition::Symbol
    legend::Any
    updates::Tuple
    notes::String
    function RecipeContract(; inputs, aesthetics, defaults=(;), partition=:preserve,
            legend=nothing, updates=(:style,), notes="")
        roles = Tuple(inputs)
        !isempty(roles) && all(role -> role isa InputRole, roles) || throw(ArgumentError("inputs must contain InputRole declarations."))
        length(unique(role.name for role in roles)) == length(roles) || throw(ArgumentError("Input names must be unique."))
        partition in (:preserve, :panel) || throw(ArgumentError("partition must be :preserve or :panel."))
        legend === nothing || legend isa Type && legend <: Makie.Plot || throw(ArgumentError("legend must be a native Makie plot type or nothing."))
        all(update -> update in (:style, :values, :length), updates) || throw(ArgumentError("Unknown update capability."))
        mapping = Dict{Union{Int,Symbol},Any}(pairs(aesthetics))
        Set(key for key in keys(mapping) if key isa Int) == Set(eachindex(roles)) ||
            throw(ArgumentError("Every positional input must declare an aesthetic."))
        for role in values(mapping)
            _aesthetic(role, defaults)
        end
        new(roles, mapping, defaults, partition, legend, Tuple(updates), String(notes))
    end
end

function _aesthetic(role::Symbol, defaults)
    haskey(AESTHETICS, role) || throw(ArgumentError("Unknown aesthetic role: $role."))
    return AESTHETICS[role]
end

function _aesthetic(role::Pair, defaults)
    attribute, choices = role
    attribute isa Symbol && choices isa NamedTuple && haskey(defaults, attribute) ||
        throw(ArgumentError("An attribute-dependent aesthetic needs named choices and a default."))
    haskey(choices, defaults[attribute]) || throw(ArgumentError("Aesthetic choices do not cover the default $attribute."))
    return attribute => AoG.dictionary([name => _aesthetic(value, defaults) for (name, value) in pairs(choices)])
end

_aesthetic(role, defaults) = throw(ArgumentError("Invalid aesthetic declaration: $role."))

"""
    recipe_contract(recipe_type)

Return the [`RecipeContract`](@ref) for a recipe type. Extend this function
for recipe types owned by your package; no global registry is modified.
"""
function recipe_contract end

"""Convert a recipe contract into AoG's aesthetic mapping dictionary."""
recipe_aesthetics(recipe) = recipe_aesthetics(recipe_contract(recipe))
recipe_aesthetics(contract::RecipeContract) = AoG.Dictionary{Union{Int,Symbol},Any}(
    AoG.dictionary([key => _aesthetic(role, contract.defaults) for (key, role) in contract.aesthetics]))
"""Return contract defaults in the AoG dictionary format."""
recipe_defaults(recipe) = AoG.dictionary(pairs(recipe_contract(recipe).defaults))
"""Return whether AoG may merge visual groups within a panel."""
recipe_mergeable(recipe) = recipe_contract(recipe).partition == :panel

"""Build legend elements using the native legend delegate in the contract."""
function recipe_legend(recipe, attributes, scales)
    native = recipe_contract(recipe).legend
    native === nothing && throw(ArgumentError("No legend strategy declared for $recipe."))
    return AoG.legend_elements(native, attributes, scales)
end

"""
    validate_recipe(recipe_type, inputs...) -> Bool

Validate a recipe contract against Makie attributes and, when inputs are
provided, check positional arity, equal lengths, missing values, and numeric
finite-value requirements. Numeric coordinates must be real; numeric categorical
and identifier keys must be finite. Non-numeric coordinates are allowed for AoG
categories. Throws `ArgumentError` with an actionable message.
"""
function validate_recipe(recipe, arguments...)
    applicable(recipe_contract, recipe) || throw(ArgumentError("No recipe_contract is declared for $recipe."))
    contract = recipe_contract(recipe)
    attributes = Set(Makie.attribute_names(recipe))
    for key in keys(contract.aesthetics)
        key isa Symbol && !(key in attributes) && throw(ArgumentError("$recipe has no mapped attribute :$key."))
    end
    all(key -> key in attributes, keys(contract.defaults)) || throw(ArgumentError("Recipe defaults name unavailable attributes."))
    for role in values(contract.aesthetics)
        role isa Pair && !(first(role) in attributes) && throw(ArgumentError("Missing aesthetic selector attribute $(first(role))."))
    end
    isempty(arguments) && return true
    length(arguments) == length(contract.inputs) || throw(ArgumentError("Wrong number of inputs for $recipe."))
    all(values -> values isa AbstractVector, arguments) || throw(ArgumentError("Input validation expects aligned vectors."))
    all(values -> length(values) == length(first(arguments)), arguments) || throw(ArgumentError("Input lengths differ."))
    for (role, values) in zip(contract.inputs, arguments)
        any(ismissing, values) && throw(ArgumentError("Missing values in $(role.name); handle them explicitly."))
        if role.kind == :continuous
            all(value -> value isa Real && isfinite(value), values) || throw(ArgumentError("$(role.name) must contain finite real values."))
        elseif role.kind == :coordinate
            all(value -> !(value isa Number) || (value isa Real && isfinite(value)), values) || throw(ArgumentError("$(role.name) numeric coordinates must be finite real values."))
        elseif role.kind in (:categorical, :identifier)
            all(value -> !(value isa Number) || isfinite(value), values) || throw(ArgumentError("$(role.name) contains nonfinite category keys."))
        end
    end
    return true
end

"""
    describe_recipe(recipe)

Return a human-readable `String` describing a recipe's declared AoG contract.

# Arguments
- `recipe`: A native Makie plot type with a `recipe_contract` method.

# Returns
A multiline summary of the recipe type, positional input names and kinds,
partition strategy, supported updates, legend type, and contract notes.
This function describes the declaration; use `validate_recipe` to validate it
or to check concrete input vectors against it.

# Example
```julia
include(joinpath(pkgdir(AoGRecipeUtil), "examples", "custom_recipe.jl"))
using .CustomAoGRecipeExample
println(describe_recipe(OffsetDots))
```
"""
function describe_recipe(recipe)
    contract = recipe_contract(recipe)
    return join(("Recipe: $recipe", "Inputs: " * join(["$(role.name)::$(role.kind)" for role in contract.inputs], ", "),
        "AoG partition: $(contract.partition)", "Declared updates: $(join(contract.updates, ", "))",
        "Legend: $(contract.legend)", contract.notes), '\n')
end
