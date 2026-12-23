# AoGRecipeUtil

[![Julia 1.12+](https://img.shields.io/badge/Julia-1.12%2B-7B61A8?style=flat-square&logo=julia&logoColor=white)](Project.toml)
[![Version 0.1.0](https://img.shields.io/badge/version-0.1.0-475569?style=flat-square)](Project.toml)
[![Developer guide](https://img.shields.io/badge/docs-developer_guide-087F8C?style=flat-square)](docs/recipes.md)
[![Makie](https://img.shields.io/badge/Makie-native_recipes-2563EB?style=flat-square)](https://docs.makie.org/)
[![AlgebraOfGraphics](https://img.shields.io/badge/AlgebraOfGraphics-composable-0F766E?style=flat-square)](https://aog.makie.org/)

[![CI](https://img.shields.io/github/actions/workflow/status/songtaogui/AoGRecipeUtil.jl/CI.yml?branch=main&style=flat-square&label=CI)](https://github.com/songtaogui/AoGRecipeUtil.jl/actions/workflows/CI.yml)
[![Coverage](https://img.shields.io/codecov/c/github/songtaogui/AoGRecipeUtil.jl/main?style=flat-square&logo=codecov)](https://codecov.io/gh/songtaogui/AoGRecipeUtil.jl)

Small development helpers for **native Makie and AlgebraOfGraphics recipes**.
Use Makie's `@recipe` to draw your geometry; use AoGRecipeUtil to declare and
validate its AoG adapter. There is no global registry or replacement layer system.

The package depends only on Makie and AlgebraOfGraphics. It does not depend on
AsteroG, HypothesisTests, HypothesisTestsExtra, or a rendering backend. CairoMakie
is used only in the examples and tests. Makie/AoG themselves remain substantial
dependencies: this package is lightweight in scope, not a minimal plotting stack.

## Installation

```julia
using Pkg
Pkg.add(url="https://github.com/songtaogui/AoGRecipeUtil.jl")
```


## Run a complete example

```julia
using AoGRecipeUtil
import AlgebraOfGraphics as AoG
import CairoMakie

include(joinpath(pkgdir(AoGRecipeUtil), "examples", "custom_recipe.jl"))
using .CustomAoGRecipeExample

validate_recipe(OffsetDots)
println(describe_recipe(OffsetDots))

table = (; group=["control", "treated"], response=[2.0, 5.0])
spec = AoG.data(table) * AoG.mapping(:group, :response, color=:group) *
    AoG.visual(OffsetDots; offset=0.1)
figure = AoG.draw(spec)
CairoMakie.save("example.png", figure)
```

The example is self-contained and does not load AsteroG. Its contract and four
short AoG adapter methods show the recommended external-package workflow.

## Tools at a glance

| Tool | Purpose |
| --- | --- |
| `InputRole`, `RecipeContract` | Declare positional roles, aesthetics, defaults, partition and legend strategy |
| `recipe_contract` | Extend this function for a plot type you own |
| `recipe_aesthetics`, `recipe_defaults`, `recipe_mergeable`, `recipe_legend` | Implement explicit AoG forwarding methods |
| `validate_recipe`, `describe_recipe` | Check declarations/data and explain the contract |
| `body_attributes`, `body_options` | Inherit and forward native reactive attributes |
| `CategoryDomain`, `category_positions`, `category_ticks` | Align categories across direct Makie layers or axes |
| `named_layer` | Label a native AoG processed layer for `subvisual` |

Read [the developer guide](docs/recipes.md) for the full adapter, grouping rules,
attribute forwarding, and limitations.

## Test

From an environment where AoGRecipeUtil has been developed:

```julia
using Pkg
Pkg.test("AoGRecipeUtil")
```

Tests exercise the external example, invalid contracts, category order, property
updates, named layers, legends, facets, and PNG rendering. They run independently
of AsteroG and do not install its statistical dependencies.

## Scope

AoGRecipeUtil provides development infrastructure, not ready-made statistical
plots. Concrete components, count tables, multi-panel templates, statistical
results, and significance annotations belong to **AsteroG**. The split is a
breaking change: import utility APIs from `AoGRecipeUtil`, not from `AsteroG`.

The current adapter targets AoG 0.12 and Makie 0.24. A contract does not implement
geometry, infer experimental design, guarantee reactive updates, or automatically
support every AoG scale. Test the behaviors your recipe declares.

`validate_recipe` rejects nonfinite numeric category/identifier keys and requires
numeric coordinates to be real and finite. Non-numeric categories remain valid.
`category_positions` consumes its input once, including stateful iterators.
`body_options` validates renamed parent attributes before forwarding their reactive
nodes; missing attributes produce an actionable error rather than a graph lookup
failure. Parent-managed attributes still need explicit `exclude` entries.

For statistical charts, keep inference outside this utility package. An AoG
analysis can compute derived p-value/count fields before scale training; a Makie
multi-axis template can share a `CategoryDomain` without pretending to be one
single-axis visual. AsteroG's bubble and rank-shift implementations illustrate
these two extension points.
