"""
    named_layer(name::Symbol)

Return a native AoG transformation labelling a single processed layer. Apply
`subvisual(name, ...)` to that layer before adding unrelated layers. This does
not name Makie child plots or combine multiple processed layers.
"""
named_layer(name::Symbol) = AoG.transformation(input -> AoG.ProcessedLayer(input; label=name))
