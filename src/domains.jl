"""Store stable category keys and positions for aligned direct Makie layers."""
struct CategoryDomain
    keys::Vector
    indices::Dict{Any,Int}
    function CategoryDomain(values; order=nothing)
        observed = collect(values)
        any(ismissing, observed) && throw(ArgumentError("Missing category keys are not supported."))
        keys = order === nothing ? unique(observed) : collect(order)
        any(ismissing, keys) && throw(ArgumentError("Missing category keys are not supported."))
        length(unique(keys)) == length(keys) || throw(ArgumentError("Category order must be unique."))
        all(key -> !(key isa Number) || isfinite(key), keys) || throw(ArgumentError("Numeric category keys must be finite."))
        indices = Dict{Any,Int}(key => index for (index, key) in enumerate(keys))
        all(key -> haskey(indices, key), observed) || throw(ArgumentError("Category order omits observed keys."))
        new(keys, indices)
    end
end

"""Convert category keys to domain positions; unknown keys throw `ArgumentError`."""
function category_positions(domain::CategoryDomain, values)
    positions = Float64[]
    for key in values
        haskey(domain.indices, key) || throw(ArgumentError("Unknown category key; use the same domain for all aligned panels."))
        push!(positions, domain.indices[key])
    end
    return positions
end

"""Return `(positions, labels)` suitable for Makie axis ticks."""
category_ticks(domain::CategoryDomain) = (collect(eachindex(domain.keys)), string.(domain.keys))
