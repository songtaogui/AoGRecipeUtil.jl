using Documenter
using DocumenterVitepress
using AoGRecipeUtil

markdown_only = get(ENV, "AOGRECIPEUTIL_DOCS_MARKDOWN_ONLY", "false") == "true"

makedocs(
    sitename = "AoGRecipeUtil.jl",
    modules = [AoGRecipeUtil],
    format = DocumenterVitepress.MarkdownVitepress(
        repo = "github.com/songtaogui/AoGRecipeUtil.jl",
        devbranch = "main",
        devurl = "dev",
        build_vitepress = !markdown_only,
    ),
    pages = [
        "Home" => "index.md",
        "Guide" => ["Why AoGRecipeUtil?" => "guide/why.md", "Build a recipe" => "guide/build.md"],
        "API Reference" => "lib/public.md",
    ],
    checkdocs = :exports,
    warnonly = false,
    remotes = nothing,
)

if !markdown_only && get(ENV, "AOGRECIPEUTIL_DOCS_DEPLOY", "false") == "true"
    DocumenterVitepress.deploydocs(; repo="github.com/songtaogui/AoGRecipeUtil.jl",
        target=joinpath(@__DIR__, "build"), branch="gh-pages", devbranch="main", push_preview=false)
end
