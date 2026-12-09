"
I check that `LmTreeMapLayout` shares its extent by weight, tiles it without overlap, makes squares of equal leaves, gives a parent the sum of its children and fills it inside its padding, gives no area to a leaf of weight 0, and refuses to place a level for another layout. Areas are compared within 0.001, as float computations give them (`assert:isNear:`).
"
Class {
	#name : 'LmTreeMapLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmTreeMapLayoutTest >> assert: actual isNear: expected [
	"Assert that two numbers, points or rectangles differ by less than 0.001, as float computations make them."

	self assert: (self distanceFrom: actual to: expected) < 0.001 description: [
		'Got {1} instead of {2}' format: {
			actual.
			expected } ]
]

{ #category : 'helpers' }
LmTreeMapLayoutTest >> distanceFrom: actual to: expected [

	actual isNumber ifTrue: [ ^ (actual - expected) abs ].
	actual isPoint ifTrue: [ ^ actual distanceTo: expected ].
	^ (actual origin distanceTo: expected origin) + (actual corner distanceTo: expected corner)
]

{ #category : 'helpers' }
LmTreeMapLayoutTest >> graphWith: aLayout [

	^ LmGraph new
		  layout: aLayout;
		  yourself
]

{ #category : 'tests - resquarify' }
LmTreeMapLayoutTest >> resquarifyResultOf: aDictionary from: aResult [
	"Leaves named by the keys of aDictionary, weighing its values, in a 100 @ 100 treemap tiled by #resquarify from aResult (or nil)."

	| graph |
	graph := self graphWith: ((self treeMapOf: 100 @ 100)
		          tiling: #resquarify;
		          weight: [ :model | aDictionary at: model ];
		          yourself).
	graph nodes: aDictionary keys sorted extent: [ :each | 10 @ 10 ].
	^ graph computeLayoutFrom: aResult
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> resultOf: aTiling [
	"Leaves 1 to 4 in a 100 @ 100 treemap tiled by aTiling."

	| graph |
	graph := self graphWith: ((self treeMapOf: 100 @ 100)
		          tiling: aTiling;
		          yourself).
	graph nodes: #( 1 2 3 4 ) extent: [ :each | 10 @ 10 ].
	^ graph computeLayout
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testBinaryKeepsTheOrderAndSplitsTheLongerSide [

	| result |
	result := self resultOf: #binary.
	"1 + 2 + 3 = 6 is the half closest to 10 / 2 among the prefixes; the square is cut across x first."
	self assert: (result boundsOfModel: 4) left isNear: 60.
	self assert: (result boundsOfModel: 4) height isNear: 100
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testChildrenFillTheirParentInsideItsPadding [

	| graph parent result inside |
	graph := self graphWith: (self treeMapOf: 200 @ 100).
	parent := graph addNode: #parent extent: 0 @ 0.
	parent padding: 5.
	graph addNode: 1 extent: 10 @ 10 in: parent.
	graph addNode: 2 extent: 10 @ 10 in: parent.
	graph addNode: 3 extent: 10 @ 10.
	result := graph computeLayout.
	inside := (result absoluteBoundsOfModel: #parent) insetBy: 5.
	self
		assert: (Rectangle merging: {
			 (result absoluteBoundsOfModel: 1).
			 (result absoluteBoundsOfModel: 2) })
		isNear: inside
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testDicePutsTheChildrenSideBySideInOrder [

	| result |
	result := self resultOf: #dice.
	#( 1 2 3 4 ) do: [ :each | self assert: (result boundsOfModel: each) height isNear: 100 ].
	#( 1 2 3 ) do: [ :each | self assert: (result boundsOfModel: each) right isNear: (result boundsOfModel: each + 1) left ]
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testEdgeLeavingATreeMapIsShown [

	| graph box result inside leaving |
	graph := LmGraph new.
	box := graph addNode: #box extent: 0 @ 0.
	box layout: (self treeMapOf: 100 @ 100).
	graph addNode: 1 extent: 10 @ 10 in: box.
	graph addNode: 2 extent: 10 @ 10 in: box.
	graph addNode: 3 extent: 10 @ 10.
	inside := graph addEdgeFromModel: 1 toModel: 2.
	leaving := graph addEdgeFromModel: 1 toModel: 3.
	result := graph computeLayout.
	self deny: (result showsEdge: inside).
	self assert: (result showsEdge: leaving)
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testEdgesInsideATreeMapAreNotShownByDefault [

	| graph result |
	graph := self graphWith: (self treeMapOf: 100 @ 100).
	graph nodes: #( 1 2 ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: 1 toModel: 2.
	result := graph computeLayout.
	self deny: (result showsEdge: graph edges first)
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testEqualLeavesBecomeSquares [

	| graph result |
	graph := self graphWith: (LmTreeMapLayout new
		          extent: 300 @ 200;
		          yourself).
	graph nodes: (1 to: 6) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	1 to: 6 do: [ :each | self assert: (result boundsOfModel: each) extent isNear: 100 @ 100 ]
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testEveryTilingSharesTheAreaByWeight [

	#( #squarify #resquarify #slice #dice #sliceDice #binary ) do: [ :tiling |
		| result |
		result := self resultOf: tiling.
		#( 1 2 3 4 ) do: [ :each | self assert: (result boundsOfModel: each) area isNear: each * 1000 ] ]
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testGraphTakesTheTreeMapExtent [

	| graph |
	graph := self graphWith: (self treeMapOf: 300 @ 200).
	graph nodes: #( 1 2 ) extent: [ :each | 10 @ 10 ].
	self assert: graph computeLayout extent equals: 300 @ 200
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testLeafOfWeightZeroGetsNoArea [

	| graph result |
	graph := self graphWith: (self treeMapOf: 100 @ 100).
	graph nodes: #( 0 1 ) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: 0) area equals: 0.
	self assert: (result boundsOfModel: 1) area isNear: 10000
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testLeavesShareTheAreaByWeight [

	| graph result |
	graph := self graphWith: (self treeMapOf: 100 @ 100).
	graph nodes: #( 1 2 3 4 ) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	#( 1 2 3 4 ) do: [ :each | self assert: (result boundsOfModel: each) area isNear: each * 1000 ]
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testLeavesTileTheExtent [

	| graph result boxes |
	graph := self graphWith: (self treeMapOf: 100 @ 100).
	graph nodes: #( 1 2 3 4 ) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	boxes := #( 1 2 3 4 ) collect: [ :each | result boundsOfModel: each ].
	self assert: (Rectangle merging: boxes) isNear: (0 @ 0 extent: 100 @ 100).
	boxes doWithIndex: [ :box :index |
		(boxes allButFirst: index) do: [ :other | self deny: ((box insetBy: 0.001) intersects: (other insetBy: 0.001)) ] ]
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testParentWeighsTheSumOfItsChildren [

	| graph parent result |
	graph := self graphWith: (self treeMapOf: 100 @ 100).
	parent := graph addNode: #parent extent: 0 @ 0.
	parent padding: 0.
	graph addNode: 3 extent: 10 @ 10 in: parent.
	graph addNode: 1 extent: 10 @ 10 in: parent.
	graph addNode: 4 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #parent) area isNear: (result boundsOfModel: 4) area
]

{ #category : 'tests - errors' }
LmTreeMapLayoutTest >> testPlacingALevelRaisesError [

	self should: [ LmTreeMapLayout new place: LmLevel instanceCollectionHierarchy ] raise: Error
]

{ #category : 'tests - resquarify' }
LmTreeMapLayoutTest >> testResquarifyFromNothingIsSquarify [

	| squarify resquarify |
	squarify := self resultOf: #squarify.
	resquarify := self resultOf: #resquarify.
	#( 1 2 3 4 ) do: [ :each | self assert: (resquarify boundsOfModel: each) equals: (squarify boundsOfModel: each) ]
]

{ #category : 'tests - resquarify' }
LmTreeMapLayoutTest >> testResquarifyKeepsTheBoxesInPlaceWhenNodesChange [
	"b is removed and e is added: the rows of a, c and d are kept, e is squarified in what is left; the areas still follow the weights and fill the extent."

	| first again weights |
	first := self
		         resquarifyResultOf: (Dictionary newFrom: {
			          (#a -> 1).
			          (#b -> 2).
			          (#c -> 3).
			          (#d -> 4) })
		         from: nil.
	weights := Dictionary newFrom: {
		           (#a -> 1).
		           (#c -> 3).
		           (#d -> 4).
		           (#e -> 2) }.
	again := self resquarifyResultOf: weights from: first.
	self assert: (again boundsOfModel: #d) origin equals: 0 @ 0.
	weights keysAndValuesDo: [ :model :weight |
		self assert: (again boundsOfModel: model) area isNear: weight * 1000.
		self assert: ((0 @ 0 extent: 100 @ 100) containsRect: ((again boundsOfModel: model) insetBy: 0.001)) ].
	self assert: ((again tilingOf: again graph) detect: [ :row | row second anySatisfy: [ :node | node model = #e ] ]) isNotNil
]

{ #category : 'tests - resquarify' }
LmTreeMapLayoutTest >> testResquarifyKeepsTheBoxesInPlaceWhenWeightsChange [
	"d is the heaviest at first, so squarify puts it at the top left; once a weighs the most, squarify moves a there, resquarify keeps the rows and only resizes them: d stays at the top left, a at the bottom right."

	| first again |
	first := self
		         resquarifyResultOf: (Dictionary newFrom: {
			          (#a -> 1).
			          (#b -> 2).
			          (#c -> 3).
			          (#d -> 4) })
		         from: nil.
	again := self
		         resquarifyResultOf: (Dictionary newFrom: {
			          (#a -> 5).
			          (#b -> 2).
			          (#c -> 3).
			          (#d -> 4) })
		         from: first.
	self assert: (again boundsOfModel: #d) origin equals: 0 @ 0.
	self assert: (again boundsOfModel: #a) corner rounded equals: 100 @ 100.
	self assert: (again boundsOfModel: #b) top equals: 0.
	self assert: (again boundsOfModel: #c) left equals: 0.
	self assert: (again boundsOfModel: #a) area isNear: 5 / 14 * 10000.
	self
		assert: ((again tilingOf: again graph) collect: [ :row | row first ])
		equals: ((first tilingOf: first graph) collect: [ :row | row first ])
]

{ #category : 'tests - resquarify' }
LmTreeMapLayoutTest >> testResquarifyKeepsTheRowsOfNestedNodes [

	| graph layout first again |
	layout := (self treeMapOf: 100 @ 100)
		          tiling: #resquarify;
		          weight: [ :model | model last asString asNumber ];
		          yourself.
	graph := self graphWith: layout.
	graph
		nodes: #( #p #q )
		extent: [ :each | 10 @ 10 ]
		children: [ :each | (Dictionary newFrom: { #p -> #( #p1 #p2 #p3 ). #q -> #( #q4 ) }) at: each ifAbsent: [ #(  ) ] ].
	first := graph computeLayout.
	again := graph computeLayoutFrom: first.
	#( #p #q #p1 #p2 #p3 #q4 ) do: [ :each | self assert: (again boundsOfModel: each) equals: (first boundsOfModel: each) ].
	self assert: (again tilingOf: (graph nodeFor: #p)) size equals: (first tilingOf: (graph nodeFor: #p)) size
]

{ #category : 'tests' }
LmTreeMapLayoutTest >> testShowEdgesRoutesTheEdgesInsideATreeMap [

	| graph result |
	graph := self graphWith: ((self treeMapOf: 100 @ 100)
		          showEdges: true;
		          yourself).
	graph nodes: #( 1 2 ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: 1 toModel: 2.
	result := graph computeLayout.
	self assert: (result showsEdge: graph edges first).
	self assert: (result routeOf: graph edges first) points size >= 2
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testSliceDiceAlternatesWithDepth [

	| graph box result |
	graph := self graphWith: ((self treeMapOf: 100 @ 100)
		          tiling: #sliceDice;
		          yourself).
	box := graph addNode: #box extent: 0 @ 0.
	graph addNode: 1 extent: 10 @ 10 in: box.
	graph addNode: 3 extent: 10 @ 10 in: box.
	graph addNode: 4 extent: 10 @ 10.
	result := graph computeLayout.
	self assert: (result absoluteBoundsOfModel: #box) height isNear: 100.
	self assert: (result absoluteBoundsOfModel: 1) width isNear: (result absoluteBoundsOfModel: 3) width
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testSliceStacksTheChildrenInOrder [

	| result |
	result := self resultOf: #slice.
	#( 1 2 3 4 ) do: [ :each | self assert: (result boundsOfModel: each) width isNear: 100 ].
	#( 1 2 3 ) do: [ :each | self assert: (result boundsOfModel: each) bottom isNear: (result boundsOfModel: each + 1) top ]
]

{ #category : 'tests - tilings' }
LmTreeMapLayoutTest >> testTilingIsSquarifyByDefault [

	self assert: LmTreeMapLayout new tiling equals: #squarify
]

{ #category : 'helpers' }
LmTreeMapLayoutTest >> treeMapOf: anExtent [
	"Answer a treemap of anExtent weighing each leaf by its model, a number."

	^ LmTreeMapLayout new
		  extent: anExtent;
		  weight: [ :model | model ];
		  yourself
]
