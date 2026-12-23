"""Return splattable native attributes, excluding parent-managed fields and `visible`."""
body_attributes(native; exclude=()) = Makie.filtered_attributes(native; exclude=(exclude..., :visible))

"""
    body_options(plot, native; exclude=(), rename=(;))

Forward reactive child options; `rename` maps child names to parent attributes.
Every forwarded attribute must exist on the parent. Exclude native attributes
managed separately by the parent recipe; missing sources raise `ArgumentError`.
"""
function body_options(plot, native; exclude=(), rename=(;))
    names = Makie.attribute_names(native)
    all(key -> key in names, keys(rename)) || throw(ArgumentError("Unknown native attribute in rename."))
    forwarded = filter(key -> !(key in exclude), names)
    sources = [get(rename, key, key) for key in forwarded]
    all(source -> source isa Symbol, sources) || throw(ArgumentError("Renamed parent attributes must be Symbols."))
    absent = filter(source -> !hasproperty(plot, source), sources)
    isempty(absent) || throw(ArgumentError("Parent recipe has no attributes $(join(absent, ", ")); declare, rename or exclude them."))
    return Dict(key => plot[source] for (key, source) in zip(forwarded, sources))
end
