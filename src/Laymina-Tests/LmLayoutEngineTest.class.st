"
I check what `LmLayoutEngine` computes: graph extent, compound node sizes with padding and minimum extent, bounds relative to the parent, per-container layouts, and edge routes in the coordinates of the common container.
"
Class {
	#name : 'LmLayoutEngineTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmLayoutEngineTest >> testChildBoundsAreRelativeToTheParent [

	| graph parent child result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 0;
		 yourself).
	graph addNode: #first extent: 50 @ 10.
	parent := graph addNode: #p extent: 0 @ 0.
	parent padding: 4.
	child := graph addNode: #c extent: 10 @ 10 in: parent.
	result := graph computeLayout.
	self assert: (result boundsOf: child) equals: (4 @ 4 extent: 10 @ 10).
	self assert: (result absoluteBoundsOf: child) equals: (54 @ 4 extent: 10 @ 10).
	self assert: (result absoluteBoundsOfModel: #c) equals: (54 @ 4 extent: 10 @ 10)
]

{ #category : 'tests' }
LmLayoutEngineTest >> testCompoundNodeIsSizedFromItsChildrenAndPadding [

	| graph parent result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 5;
		 yourself).
	parent := graph addNode: #p extent: 0 @ 0.
	parent padding: 3.
	graph addNode: #a extent: 10 @ 10 in: parent.
	graph addNode: #b extent: 10 @ 10 in: parent.
	result := graph computeLayout.
	self assert: (result boundsOf: parent) extent equals: 31 @ 16
]

{ #category : 'tests' }
LmLayoutEngineTest >> testCompoundNodeKeepsItsMinimumExtent [

	| graph parent result |
	graph := LmGraph new.
	parent := graph addNode: #p extent: 100 @ 5.
	parent padding: 0.
	graph addNode: #a extent: 10 @ 10 in: parent.
	result := graph computeLayout.
	self assert: (result boundsOf: parent) extent equals: 100 @ 10
]

{ #category : 'tests' }
LmLayoutEngineTest >> testComputeLayoutLeavesTheGraphUnchanged [

	| graph node |
	graph := LmGraph new.
	node := graph addNode: #a extent: 10 @ 10.
	graph addNode: #b extent: 10 @ 10.
	graph computeLayout.
	self assert: node extent equals: 10 @ 10.
	self assert: graph nodes size equals: 2
]

{ #category : 'tests' }
LmLayoutEngineTest >> testCrossLevelEdgeIsRoutedInTheCommonContainer [

	| graph parent edge result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 20;
		 yourself).
	graph addNode: #x extent: 10 @ 10.
	parent := graph addNode: #p extent: 0 @ 0.
	parent padding: 0.
	graph addNode: #a extent: 10 @ 10 in: parent.
	edge := graph addEdgeFromModel: #x toModel: #a.
	result := graph computeLayout.
	self assert: (result routeOf: edge) container identicalTo: graph.
	self assert: (result routeOf: edge) points asArray equals: {
		(10 @ 5).
		(30 @ 5) }
]

{ #category : 'tests' }
LmLayoutEngineTest >> testEachContainerUsesItsOwnLayout [

	| graph parent result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 0;
		 yourself).
	parent := graph addNode: #p extent: 0 @ 0.
	parent padding: 0.
	parent layout: (LmVerticalLineLayout new
		 gap: 0;
		 yourself).
	graph addNode: #a extent: 10 @ 10 in: parent.
	graph addNode: #b extent: 10 @ 10 in: parent.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) origin equals: 0 @ 10
]

{ #category : 'tests' }
LmLayoutEngineTest >> testEdgesALayoutDoesNotUseAreStillRouted [

	| graph result |
	graph := self triangleWithTreeLayout.
	graph layout usesEdgesSatisfying: [ :each | each source model ~= #a or: [ each target model ~= #c ] ].
	result := graph computeLayout.
	self assert: (result routeOf: graph edges first) points size >= 2
]

{ #category : 'tests' }
LmLayoutEngineTest >> testEmptyGraphHasAnEmptyExtent [

	self assert: LmGraph new computeLayout extent equals: 0 @ 0
]

{ #category : 'tests' }
LmLayoutEngineTest >> testExtentEnclosesTheTopLevelNodes [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 5;
		 yourself).
	graph nodes: #( 1 2 ) extent: [ :each | 10 @ (each * 10) ].
	result := graph computeLayout.
	self assert: result extent equals: 25 @ 20
]

{ #category : 'tests' }
LmLayoutEngineTest >> testExtentHoldsTheLoops [
	"A loop around the top right corner of a node reaches above and right of it: the drawing is moved down and made larger so that it holds the loop."

	| graph loop result |
	graph := LmGraph new.
	graph nodes: #( #a ) extent: [ :each | 30 @ 20 ].
	loop := graph addEdgeFromModel: #a toModel: #a.
	result := graph computeLayout.
	self assert: ((0 @ 0 extent: result extent) containsRect: (result routeOf: loop) bounds).
	self assert: (result absoluteBoundsOfModel: #a) top > 0
]

{ #category : 'tests' }
LmLayoutEngineTest >> testExtentIsUnchangedWithoutLoops [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 30 @ 20 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph layout: LmSugiyamaLayout new.
	result := graph computeLayout.
	self assert: (result absoluteBoundsOfModel: #a) top equals: 0
]

{ #category : 'tests' }
LmLayoutEngineTest >> testLayoutPlacesWithAllEdgesByDefault [

	| result |
	result := self triangleWithTreeLayout computeLayout.
	self assert: (result boundsOfModel: #c) top equals: (result boundsOfModel: #b) top
]

{ #category : 'tests' }
LmLayoutEngineTest >> testLayoutPlacesWithTheEdgesItUses [

	| graph result |
	graph := self triangleWithTreeLayout.
	graph layout usesEdgesSatisfying: [ :each | each source model ~= #a or: [ each target model ~= #c ] ].
	result := graph computeLayout.
	self assert: (result boundsOfModel: #c) top > (result boundsOfModel: #b) bottom
]

{ #category : 'tests' }
LmLayoutEngineTest >> testRouteOfSiblingsUsesTheCoordinatesOfTheirParent [

	| graph parent edge result route |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 0;
		 yourself).
	graph addNode: #first extent: 50 @ 10.
	parent := graph addNode: #p extent: 0 @ 0.
	parent padding: 0.
	parent layout: (LmHorizontalLineLayout new
		 gap: 10;
		 yourself).
	graph addNode: #a extent: 10 @ 10 in: parent.
	graph addNode: #b extent: 10 @ 10 in: parent.
	edge := graph addEdgeFromModel: #a toModel: #b.
	result := graph computeLayout.
	route := result routeOf: edge.
	self assert: route container identicalTo: parent.
	self assert: route points asArray equals: {
		(10 @ 5).
		(20 @ 5) }.
	self assert: (result absolutePointsOf: edge) asArray equals: {
		(60 @ 5).
		(70 @ 5) }
]

{ #category : 'private' }
LmLayoutEngineTest >> triangleWithTreeLayout [
	"Answer a graph #a -> #b, #a -> #c, #b -> #c laid out as a tree."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	#( #( #a #c ) #( #a #b ) #( #b #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph layout: LmTreeLayout new.
	^ graph
]
