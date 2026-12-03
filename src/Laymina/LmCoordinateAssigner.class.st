"
I am the root of the coordinate assignment phases of `LmSugiyamaLayout`: once every layer has its order, a subclass chooses the x of each vertex, and I turn layers into rows, each as tall as its tallest vertex and the layer gap below the previous one (`centersFrom:of:layerGap:`).

```
   x: chosen by a subclass, in layer order, nodeGap apart
   y: rows, each as tall as its tallest vertex
   layer 1   [a]      [BB]        row height = height of BB
             ...... layerGap (+ room for cluster borders) ......
   layer 2      [c]  .  [d]       . = dummy vertex (a bend)
```

## Examples

```
LmBrandesKoepfCoordinateAssigner exampleLongEdge.
LmSimpleCoordinateAssigner exampleLongEdge
```

## Design Rationale

- Subclasses only decide x; y depends only on the layers, so it is computed once here.
- `LmBrandesKoepfCoordinateAssigner` (the default) makes long edges straight; `LmSimpleCoordinateAssigner` gives more compact drawings where long edges may zigzag.

## Usage

1. `LmSugiyamaLayout>>initialize` creates the default one; `LmSugiyamaLayout>>coordinateAssigner:` replaces it.
2. `LmSugiyamaLayout>>placeComponent:` sends `centersOf:nodeGap:layerGap:` with the `LmLayering` whose crossings were reduced, and reads the centers of the nodes and of the dummy vertices (the bends of long edges).

Subclasses are stateless: one instance can serve many layouts.

## Invariants and Assumptions

- Within a layer, centers keep the order of the layer, and the borders of two neighbors are at least the node gap apart.
"
Class {
	#name : 'LmCoordinateAssigner',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'instances' }
LmCoordinateAssigner class >> instanceDefault [
	"The coordinate assigner LmSugiyamaLayout uses by default."

	<sampleInstance>
	^ LmBrandesKoepfCoordinateAssigner new
]

{ #category : 'accessing' }
LmCoordinateAssigner >> alignment: aSymbol [
	"Only Brandes and Koepf runs in several alignments; other assigners ignore it."

	
]

{ #category : 'private' }
LmCoordinateAssigner >> centersFrom: aDictionary of: aLayering layerGap: aLayerGap [
	"Answer the center of each vertex from its x in aDictionary: each layer is as tall as its tallest vertex and aLayerGap below the previous one, plus the room cluster borders need there (LmLayering>>extraGapBelow:); vertices are centered in it."

	| centers top |
	centers := IdentityDictionary new.
	top := 0.
	aLayering layers doWithIndex: [ :layer :index |
		| height |
		height := layer inject: 0 into: [ :max :each | max max: (aLayering extentOf: each) y ].
		layer do: [ :each | centers at: each put: (aDictionary at: each) @ (top + (height / 2.0)) ].
		top := top + height + aLayerGap + (aLayering extraGapBelow: index) ].
	^ centers
]

{ #category : 'assigning' }
LmCoordinateAssigner >> centersOf: aLayering nodeGap: aGap layerGap: aLayerGap [
	"Answer an IdentityDictionary mapping each vertex of aLayering to its center. Layers are rows from top to bottom, keeping their order, with at least aGap between the borders of two neighbors."

	^ self subclassResponsibility
]
