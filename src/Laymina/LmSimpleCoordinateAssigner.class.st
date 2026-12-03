"
I am a coordinate assignment phase of `LmSugiyamaLayout` (see `LmCoordinateAssigner`): within each layer the order is kept with at least the node gap between neighbors, and a few passes pull each vertex toward the mean x of its neighbors in the adjacent layer. `LmBrandesKoepfCoordinateAssigner` is the default; choose me (`LmSugiyamaLayout class>>instanceSimpleCoordinates`) for more compact drawings.

```
   layer above:   [a]          [b]
                     \        /
   layer:             [c]          c is pulled toward the mean x of a
                                   and b, keeping its order and the
                                   node gap with its neighbors
```

## Examples

```
LmSimpleCoordinateAssigner exampleLongEdge
```

## Design Rationale

- Each alignment pass averages a left-to-right and a right-to-left greedy placement; both respect the gaps, so their mean does too, and it does not drift to one side.
- **Long edges zigzag.** A dummy vertex is pulled toward its two neighbors like any vertex, but competes for room with the nodes of a wide layer and gets pushed aside: in the large sample of `LmSugiyamaLayout`, 5 of 124 long edges are straight (all with `LmBrandesKoepfCoordinateAssigner`), and the bends are more than twice as many (699 against 298).
- **Compact.** Edges are 15 to 35 percent shorter than with `LmBrandesKoepfCoordinateAssigner` on most graphs, and the drawing is often smaller, since no column of dummies keeps its room.
- Means are floats: exact fractions grew at each pass.

## Usage

`LmSugiyamaLayout` sends me `centersOf:nodeGap:layerGap:` when installed with `coordinateAssigner:`. I am stateless.
"
Class {
	#name : 'LmSimpleCoordinateAssigner',
	#superclass : 'LmCoordinateAssigner',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmSimpleCoordinateAssigner class >> exampleLongEdge [
	"Inspect the centers of the vertices of a layering with a long edge, its dummy vertex included."

	<example>
	^ (self instanceDefault centersOf: LmLayering instanceWithLongEdge nodeGap: 20 layerGap: 40) inspect
]

{ #category : 'instances' }
LmSimpleCoordinateAssigner class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'private' }
LmSimpleCoordinateAssigner >> align: aLayer toward: aBlock separation: aSeparationBlock in: aDictionary [
	"Move each vertex of aLayer toward the mean center of its neighbors (answered by aBlock), keeping the order and the smallest distance between neighbor centers (answered by aSeparationBlock): the result is the mean of a left-to-right and a right-to-left greedy placement, which both respect the distances. Means are floats: exact fractions would grow at each pass."

	| wanted fromLeft fromRight |
	aLayer ifEmpty: [ ^ self ].
	wanted := aLayer collect: [ :each |
		          | neighbors |
		          neighbors := aBlock value: each.
		          neighbors
			          ifEmpty: [ aDictionary at: each ]
			          ifNotEmpty: [
			          (neighbors inject: 0 into: [ :sum :neighbor | sum + (aDictionary at: neighbor) ]) / neighbors size asFloat ] ].
	fromLeft := wanted copy.
	2 to: aLayer size do: [ :index |
		fromLeft
			at: index
			put:
			((fromLeft at: index) max:
				 (fromLeft at: index - 1) + (aSeparationBlock value: (aLayer at: index - 1) value: (aLayer at: index))) ].
	fromRight := wanted copy.
	aLayer size - 1 to: 1 by: -1 do: [ :index |
		fromRight
			at: index
			put:
			((fromRight at: index) min:
				 (fromRight at: index + 1) - (aSeparationBlock value: (aLayer at: index) value: (aLayer at: index + 1))) ].
	aLayer doWithIndex: [ :each :index | aDictionary at: each put: (fromLeft at: index) + (fromRight at: index) / 2.0 ]
]

{ #category : 'assigning' }
LmSimpleCoordinateAssigner >> centersOf: aLayering nodeGap: aGap layerGap: aLayerGap [
	"Answer an IdentityDictionary mapping each vertex of aLayering to its center. Layers are rows from top to bottom; within a row the order of the layering is kept, with at least the gap the layering asks between neighbors. A few passes move each vertex toward the mean of its neighbors in the adjacent row."

	| xs separation |
	xs := IdentityDictionary new.
	aLayering layers do: [ :each |
		each ifNotEmpty: [
			self
				pack: each
				of: aLayering
				gap: aGap
				into: xs ] ].
	separation := [ :left :right | aLayering separationBetween: left and: right nodeGap: aGap ].
	4 timesRepeat: [
		2 to: aLayering layers size do: [ :each |
			self
				align: (aLayering layers at: each)
				toward: [ :vertex | aLayering predecessorsOf: vertex ]
				separation: separation
				in: xs ].
		aLayering layers size - 1 to: 1 by: -1 do: [ :each |
			self
				align: (aLayering layers at: each)
				toward: [ :vertex | aLayering successorsOf: vertex ]
				separation: separation
				in: xs ] ].
	^ self centersFrom: xs of: aLayering layerGap: aLayerGap
]

{ #category : 'private' }
LmSimpleCoordinateAssigner >> pack: aLayer of: aLayering gap: aGap into: aDictionary [
	"Put the vertices of aLayer side by side from 0, as close as the layering allows (node and edge gaps)."

	| x previous |
	x := (aLayering extentOf: aLayer first) x / 2.0.
	aDictionary at: aLayer first put: x.
	previous := aLayer first.
	aLayer allButFirstDo: [ :each |
		x := x + (aLayering separationBetween: previous and: each nodeGap: aGap).
		aDictionary at: each put: x.
		previous := each ]
]
