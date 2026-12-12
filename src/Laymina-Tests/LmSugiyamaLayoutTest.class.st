"
I check `LmSugiyamaLayout` and its phases: downward edges, bends of long edges, broken cycles, crossing reduction, gaps, crossing counts and layering.
"
Class {
	#name : 'LmSugiyamaLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmSugiyamaLayoutTest >> binaryTreeOf: anExtent [
	"Answer a complete binary tree of 15 nodes of anExtent, numbered as in a heap: node i has children 2i and 2i + 1."

	| graph |
	graph := LmGraph new.
	1 to: 15 do: [ :each | graph addNode: each extent: anExtent ].
	2 to: 15 do: [ :each | graph addEdgeFromModel: each // 2 toModel: each ].
	^ graph
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> chainWithAMinimumLength [
	"A chain a -> b -> c whose edge from a to b must cross three layers."

	| graph |
	graph := LmGraph new.
	#( #a #b #c ) do: [ :each | graph addNode: each extent: 10 @ 10 ].
	(graph addEdgeFromModel: #a toModel: #b) minimumLength: 3.
	graph addEdgeFromModel: #b toModel: #c.
	^ graph
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> childrenOrderOf: aLayout [
	"Lay out a root with three children, #c #a #b in that order, with aLayout; answer the children from left to right."

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #r #c #a #b ) extent: [ :each | 20 @ 10 ].
	#( #c #a #b ) do: [ :each | graph addEdgeFromModel: #r toModel: each ].
	graph layout: aLayout.
	result := graph computeLayout.
	^ #( #c #a #b ) asSortedCollection: [ :x :y | (result boundsOfModel: x) left <= (result boundsOfModel: y) left ]
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> columnsLoopResult [
	"Answer the loop graph laid out with layers as columns: a and c in the first column, a with a loop."

	| graph |
	graph := self loopGraph.
	graph layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 yourself).
	^ graph computeLayout
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> crossedGraph [
	"In insertion order, a1-b2 and a2-b1 cross."

	| graph |
	graph := self graphWithEdges: #(  ).
	#( #a1 #a2 #b1 #b2 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a1 toModel: #b2.
	graph addEdgeFromModel: #a2 toModel: #b1.
	^ graph
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> does: aSegment cross: anotherSegment [
	"Segments are (upper position @ lower position); they cross when their ends are in opposite orders."

	| upperDifference lowerDifference |
	upperDifference := aSegment x - anotherSegment x.
	lowerDifference := aSegment y - anotherSegment y.
	^ upperDifference * lowerDifference < 0
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> fanGraphConcentrating: aBoolean [
	"Answer a graph where a has a chain a b x y and long edges to c, d and e, which y also reaches: the edges from a go through three layers."

	| graph |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 concentrates: aBoolean;
		 yourself).
	graph nodes: #( #a #b #x #y #c #d #e ) extent: [ :each | 30 @ 20 ].
	#( #( #a #b ) #( #b #x ) #( #x #y ) #( #a #c ) #( #a #d ) #( #a #e ) #( #y #c ) #( #y #d ) #( #y #e ) ) do: [ :each |
		graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> gapBetweenAAndCWith: aLayout [

	| result a c |
	result := (self loopGraph
		           layout: aLayout;
		           yourself) computeLayout.
	a := result boundsOfModel: #a.
	c := result boundsOfModel: #c.
	^ a left < c left
		  ifTrue: [ c left - a right ]
		  ifFalse: [ a left - c right ]
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> graphWithEdges: anArray [
	"anArray holds pairs of models; every model gets a 20 @ 10 node, in order of appearance."

	| graph |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 layerGap: 30;
		 nodeGap: 10;
		 yourself).
	graph router: LmPolylineRouter new.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 20 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ graph
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> graphWithEdges: anArrayOfPairs nodes: anArrayOfModels [
	"Answer a graph of the models of anArrayOfModels, in that order, 20 @ 20 each, with an edge for each pair, in order."

	| graph |
	graph := LmGraph new.
	anArrayOfModels do: [ :each | graph addNode: each extent: 20 @ 20 ].
	anArrayOfPairs do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> incomingGraph [
	"t gets its edge from b before its edge from a; b also points to u, right of t, so crossing reduction puts a left of b."

	^ self graphWithEdges: #( #( #b #t ) #( #a #t ) #( #b #u ) ) nodes: #( #a #b #t #u )
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> isAcyclic: aCollectionOfConnections [
	"Answer whether the connections (source -> target) have no cycle: removing sources one by one removes every node."

	| inDegrees sources removed |
	inDegrees := IdentityDictionary new.
	aCollectionOfConnections do: [ :each |
		inDegrees at: each key ifAbsentPut: [ 0 ].
		inDegrees at: each value put: (inDegrees at: each value ifAbsent: [ 0 ]) + 1 ].
	sources := (inDegrees keys select: [ :each | (inDegrees at: each) = 0 ]) asOrderedCollection.
	removed := 0.
	[ sources isEmpty ] whileFalse: [
		| node |
		node := sources removeFirst.
		removed := removed + 1.
		aCollectionOfConnections do: [ :each |
			each key == node ifTrue: [
				inDegrees at: each value put: (inDegrees at: each value) - 1.
				(inDegrees at: each value) = 0 ifTrue: [ sources add: each value ] ] ] ].
	^ removed = inDegrees size
]

{ #category : 'tests - labels' }
LmSugiyamaLayoutTest >> labelledGraphWith: aLayout [
	"a above b and c; the edge a -> b carries a label 60 @ 12; c sits beside b. Edges follow their bends (polyline router)."

	| graph |
	graph := LmGraph new.
	#( #a #b #c ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	(graph addEdgeFromModel: #a toModel: #b) labelExtent: 60 @ 12.
	graph addEdgeFromModel: #a toModel: #c.
	graph layout: aLayout.
	graph router: LmPolylineRouter new.
	^ graph
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> layeringOf: aGraph [
	"Answer the layering LmSugiyamaLayout reduces the crossings of, for the top level of aGraph, assumed connected enough to be one problem."

	| level mapping acyclic |
	level := LmLevel childrenOf: aGraph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	^ LmLayering level: level layers: (LmShortEdgesLayerer new layersOf: level connections: acyclic) connections: acyclic
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> layersOf: aGraph with: aLayerer [
	"Answer the layer of the model of each node of aGraph, assumed acyclic, given by aLayerer."

	| level layers |
	level := LmLevel childrenOf: aGraph.
	layers := aLayerer layersOf: level connections: level connections.
	^ aGraph nodes inject: Dictionary new into: [ :result :each |
		  result
			  at: each model put: (layers at: each);
			  yourself ]
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> loopGraph [
	"a and c on the first layer, both above b; a has a loop."

	| graph |
	graph := LmGraph new.
	#( #a #c #b ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #c toModel: #b.
	graph addEdgeFromModel: #a toModel: #a.
	^ graph
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> middleLayerWidthWith: aLayout [
	"Answer the distance between the outermost bends of the long edges."

	| graph result xs |
	graph := self parallelLongEdgesGraph.
	graph layout: aLayout.
	result := graph computeLayout.
	xs := (graph edges flatCollect: [ :each | result absoluteWaypointsOf: each ]) collect: [ :each | each x ].
	^ xs max - xs min
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> outgoingGraph [
	"r adds its edge to b before its edge to a; s, left of r, also points to a, so crossing reduction puts a left of b."

	^ self graphWithEdges: #( #( #r #b ) #( #r #a ) #( #s #a ) ) nodes: #( #s #r #a #b )
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> pairwiseCrossingCountBelow: anIndex of: aLayering [
	"Count the crossings between layer anIndex and the next by comparing every pair of segments, each segment as (upper position @ lower position)."

	| upper lower segments count |
	upper := aLayering layers at: anIndex.
	lower := aLayering layers at: anIndex + 1.
	segments := upper flatCollect: [ :each |
		            (aLayering successorsOf: each) collect: [ :target | (upper indexOf: each) @ (lower indexOf: target) ] ].
	count := 0.
	segments doWithIndex: [ :segment :index |
		count := count + ((segments allButFirst: index) count: [ :other | self does: segment cross: other ]) ].
	^ count
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> parallelLongEdgesGraph [
	"Top nodes t1, t2, t3 joined to bottom nodes b1, b2, b3 both directly and through a middle node m: the direct edges are long and go through three dummies beside m."

	| graph |
	graph := LmGraph new.
	#( #t1 #t2 #t3 #m #b1 #b2 #b3 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	#( #( #t1 #b1 ) #( #t2 #b2 ) #( #t3 #b3 ) ) do: [ :each |
		graph addEdgeFromModel: each first toModel: #m.
		graph addEdgeFromModel: #m toModel: each last.
		graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> reversedIn: aMapping [
	"Answer the connections aMapping reverses, as model associations, sorted."

	^ (aMapping associations
		   select: [ :each | each key ~= each value ]
		   thenCollect: [ :each | each key key model -> each key value model ]) asArray sorted: [ :x :y |
		  x key < y key or: [ x key = y key and: [ x value <= y value ] ] ]
]

{ #category : 'helpers' }
LmSugiyamaLayoutTest >> rowsOf: aCollectionOfNodes in: aResult [
	"Answer the nodes of each layer (row of the drawing), left to right."

	^ (aCollectionOfNodes groupedBy: [ :each | (aResult absoluteBoundsOf: each) center y rounded ]) values collect: [ :row |
		  row asArray sort: [ :a :b | (aResult absoluteBoundsOf: a) center x < (aResult absoluteBoundsOf: b) center x ] ]
]

{ #category : 'tests - groups' }
LmSugiyamaLayoutTest >> testAGroupedLongEdgeIsStraight [
	"a and c in one group, joined by a long edge through a bend: the edge goes straight down."

	| graph result route |
	graph := self graphWithEdges: #( #( #a #c ) #( #a #b ) #( #b #c ) #( #p #b ) #( #p #q ) #( #q #c ) ) nodes: #( #p #a #q #b #c ).
	graph layout: (LmSugiyamaLayout new
		 groupBlock: [ :model | (#( #a #c ) includes: model) ifTrue: [ #g ] ];
		 yourself).
	result := graph computeLayout.
	route := result routeOf: (graph edges detect: [ :each | each source model = #a and: [ each target model = #c ] ]).
	self assert: (route points collect: [ :each | each x ] as: Set) size equals: 1
]

{ #category : 'tests - labels' }
LmSugiyamaLayoutTest >> testALabelledEdgeBendsWhereItsLabelGoes [

	| graph result edge waypoints |
	graph := self labelledGraphWith: LmSugiyamaLayout new.
	result := graph computeLayout.
	edge := graph edges first.
	waypoints := result absoluteWaypointsOf: edge.
	self assert: waypoints size equals: 2.
	self assert: (result routeOf: edge) labelCenter equals: waypoints first + waypoints last / 2
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> testALoopMakesRoomBesideItsNode [

	self assert: (self gapBetweenAAndCWith: LmSugiyamaLayout new) >= (LmSugiyamaLayout new nodeGap + LmSugiyamaLayout new loopSize)
]

{ #category : 'tests - alignment' }
LmSugiyamaLayoutTest >> testAlignmentChangesTheDrawing [

	| left right |
	left := (self parallelLongEdgesGraph
		         layout: (LmSugiyamaLayout new
			          alignment: #upLeft;
			          yourself);
		         computeLayout) boundsOfModel: #m.
	right := (self parallelLongEdgesGraph
		          layout: (LmSugiyamaLayout new
			           alignment: #upRight;
			           yourself);
		          computeLayout) boundsOfModel: #m.
	self deny: left equals: right
]

{ #category : 'tests - alignment' }
LmSugiyamaLayoutTest >> testAlignmentIsBalancedByDefault [

	self assert: LmSugiyamaLayout new alignment equals: #balanced
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testAnEdgeToAFarNodeLeavesThroughTheBorderFacingTheNextLayer [
	"a is above b and far to its left: clipped on the line between their centers, the edge would leave a through its right side; it leaves through its bottom and enters b through its top."

	| graph result edge points a b |
	graph := LmGraph new.
	graph layout: LmSugiyamaLayout new.
	graph nodes: #( #a #x #y #z #b ) extent: [ :each | 40 @ 20 ].
	#( #( #a #b ) #( #x #y ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph router: LmPolylineRouter new.
	result := graph computeLayout.
	edge := graph edges first.
	points := result absolutePointsOf: edge.
	a := result boundsOfModel: #a.
	b := result boundsOfModel: #b.
	self assert: points first y equals: a bottom.
	self assert: points last y equals: b top.
	self assert: (points first x between: a left and: a right).
	self assert: (points last x between: b left and: b right)
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testBottomUpOrientationPutsTargetsAbove [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #bottomUp.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) bottom < (result boundsOfModel: #a) top
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testChildrenKeepTheGraphOrderByDefault [

	self assert: (self childrenOrderOf: LmSugiyamaLayout new) asArray equals: #( #c #a #b )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testChildrenSortBlockSortsTheNodesOfALayer [

	self
		assert: (self childrenOrderOf: (LmSugiyamaLayout new
			  childrenSortBlock: [ :x :y | x <= y ];
			  yourself)) asArray
		equals: #( #a #b #c )
]

{ #category : 'tests - phases' }
LmSugiyamaLayoutTest >> testChoosingAPhaseByNameSetsANewPhaseOfThatKind [

	| layout |
	layout := LmSugiyamaLayout new.
	layout
		cycleRemoval: #greedy;
		layering: #shortEdges;
		crossingReduction: #barycenter;
		coordinateAssignment: #simple.
	self assert: layout cycleRemover class equals: LmGreedyCycleRemover.
	self assert: layout layerer class equals: LmShortEdgesLayerer.
	self assert: layout crossingReducer class equals: LmBarycenterCrossingReducer.
	self assert: layout coordinateAssigner class equals: LmSimpleCoordinateAssigner
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testComponentsWrapAtTheMaximumLayerWidth [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: 10) extent: [ :each | 30 @ 20 ].
	graph layout: (LmSugiyamaLayout new
		 maximumLayerWidth: 100;
		 yourself).
	self assert: graph computeLayout extent x <= 100
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> testConcentrateMakesTheDrawingNarrower [

	| wide narrow |
	wide := (self fanGraphConcentrating: false) computeLayout bounds width.
	narrow := (self fanGraphConcentrating: true) computeLayout bounds width.
	self assert: narrow < wide
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> testConcentrateMergesTheDummiesOfEdgesFromOneNode [

	| graph level layering dummies |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #b #d ) #( #a #c ) #( #a #d ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	layering := LmLayering
		            level: level
		            layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	self assert: layering vertexCount equals: 6.
	layering concentrate.
	self assert: layering vertexCount equals: 5.
	dummies := (layering layers at: 2) select: [ :each | each isDummyVertex ].
	self assert: dummies size equals: 1.
	self assert: (layering successorsOf: dummies first) size equals: 2
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> testConcentratedEdgesShareTheirBends [
	"Each of the three edges crosses three layers, entering and leaving each one: six bends, the same for all."

	| waypoints |
	waypoints := self waypointsFrom: #a in: (self fanGraphConcentrating: true).
	self assert: waypoints size equals: 3.
	self assert: waypoints first size equals: 6.
	self assert: waypoints asSet size equals: 1
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCoordinatesAreNotFractions [

	| result |
	result := LmSugiyamaLayout samplePackages graph computeLayout.
	result graph nodes do: [ :each |
		| origin |
		origin := (result absoluteBoundsOf: each) origin.
		self deny: (origin x isFraction or: [ origin y isFraction ]) description: each model ]
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCrossingCountAgreesWithPairwiseCounting [

	| layering random |
	layering := self layeringOf: LmSugiyamaLayout sampleLargeGraph graph.
	random := Random seed: 42.
	1 to: layering layers size do: [ :each | layering layerAt: each put: ((layering layers at: each) asArray shuffleBy: random) ].
	1 to: layering layers size - 1 do: [ :each |
	self assert: (layering crossingCountBelow: each) equals: (self pairwiseCrossingCountBelow: each of: layering) ].
	self assert: layering crossingCount > 1000
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCrossingsAreRemovedWhenPossible [

	| result |
	result := self crossedGraph computeLayout.
	self assert: (result boundsOfModel: #b2) left < (result boundsOfModel: #b1) left
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testCycleIsBrokenAndItsReversedEdgeStillGoesFromSourceToTarget [

	| graph result back |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) ).
	back := graph edges last.
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 ).
	self assert: (result routeOf: back) startPoint y > (result routeOf: back) endPoint y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testDepthFirstCycleRemoverReversesTheEdgeClosingACycle [

	| graph level mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #a ) ).
	level := LmLevel childrenOf: graph.
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	self assert: (mapping at: (graph nodeFor: #b) -> (graph nodeFor: #a)) equals: (graph nodeFor: #a) -> (graph nodeFor: #b)
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testDepthFirstCycleRemoverReversesTwoEdgesToBreakTwoCycles [
	"The case LmGreedyCycleRemover does better on."

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) #( #b #d ) #( #d #a ) ).
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) size equals: 2
]

{ #category : 'tests - wrapping' }
LmSugiyamaLayoutTest >> testEdgeAcrossACutGoesAroundTheChunks [

	| graph result points source target |
	graph := LmSugiyamaLayout sampleLongPipelineWrapped graph.
	result := graph computeLayout.
	source := result absoluteBoundsOf: (graph nodeFor: #s6).
	target := result absoluteBoundsOf: (graph nodeFor: #s7).
	points := result absolutePointsOf: (graph edges detect: [ :each | each source model = #s6 ]).
	self assert: (points detectMax: [ :each | each y ]) y > source bottom.
	self assert: (points detectMin: [ :each | each y ]) y < target top.
	self assert: points last y <= target top
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> testEdgeGapIsTheNodeGapByDefault [

	self assert: LmSugiyamaLayout new edgeGap equals: LmSugiyamaLayout new nodeGap
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> testEdgeGapSeparatesTwoDummies [

	| layering dummy |
	layering := LmLayering instanceWithLongEdge.
	layering edgeGap: 4.
	dummy := (layering layers flatCollect: [ :each | each ]) detect: [ :each | each isKindOf: LmDummyVertex ].
	self assert: (layering separationBetween: dummy and: dummy nodeGap: 30) equals: 4
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testEdgeOrderIsAChoiceParameter [

	| parameter |
	parameter := LmSugiyamaLayout parameters detect: [ :each | each selector = #edgeOrder ].
	self assert: parameter choices asArray equals: #( #free #outgoing #incoming )
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testEdgeOrderIsFreeByDefault [

	self assert: LmSugiyamaLayout new edgeOrder equals: #free.
	self assert: (self xOf: #a in: self outgoingGraph with: LmSugiyamaLayout new)
		< (self xOf: #b in: self outgoingGraph with: LmSugiyamaLayout new)
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> testEdgesDoNotConcentrateByDefault [

	| waypoints |
	waypoints := self waypointsFrom: #a in: (self fanGraphConcentrating: false).
	self assert: waypoints asSet size equals: 3
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> testEdgesIntoOneNodeConcentrate [

	| graph result waypoints |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 concentrates: true;
		 yourself).
	graph nodes: #( #a #b #c #q #r #z ) extent: [ :each | 30 @ 20 ].
	#( #( #q #r ) #( #r #z ) #( #a #q ) #( #b #q ) #( #c #q ) #( #a #z ) #( #b #z ) #( #c #z ) ) do: [ :each |
		graph addEdgeFromModel: each first toModel: each last ].
	result := graph computeLayout.
	waypoints := graph edges
		             select: [ :each | each target model = #z and: [ each source model ~= #r ] ]
		             thenCollect: [ :each | result absoluteWaypointsOf: each ].
	self assert: waypoints first size equals: 4.
	self assert: waypoints asSet size equals: 1
]

{ #category : 'tests - groups' }
LmSugiyamaLayoutTest >> testEdgesLeavingAGroupAreNotStraightened [
	"Only edges whose ends are both in one group count: a and b are in two groups."

	| layout |
	layout := LmSugiyamaLayout new
		          groupBlock: [ :model |
			          model = #a
				          ifTrue: [ #one ]
				          ifFalse: [ model = #b ifTrue: [ #two ] ] ];
		          yourself.
	self
		assert: (self xsOf: #( #a #b #c ) in: self zigzagGraph with: layout)
		equals: (self xsOf: #( #a #b #c ) in: self zigzagGraph with: LmSugiyamaLayout new)
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testEdgesPointDownward [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 )
]

{ #category : 'tests - model order' }
LmSugiyamaLayoutTest >> testGivenModelOrderKeepsTheGraphOrderInEachLayer [

	| graph result order |
	graph := LmSugiyamaLayout samplePackages graph.
	graph layout modelOrder: #given.
	result := graph computeLayout.
	order := IdentityDictionary new.
	graph nodes doWithIndex: [ :each :index | order at: each put: index ].
	(LmLevel childrenOf: graph) components do: [ :component |
		(self rowsOf: component nodes in: result) do: [ :row |
			| ranks |
			ranks := row collect: [ :each | order at: each ].
			self assert: ranks equals: ranks sorted ] ]
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverAnswersAcyclicConnections [

	| graph mapping |
	graph := LmSugiyamaLayout sampleLargeGraph graph.
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self isAcyclic: mapping values)
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverBreaksTiesInLevelOrder [

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #a ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) equals: { (#b -> #a) }
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverKeepsAnAcyclicGraph [

	| graph mapping |
	graph := self graphWithEdges: #( #( #d #a ) #( #a #b ) #( #a #c ) #( #b #c ) #( #c #e ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) isEmpty
]

{ #category : 'tests - cycle removal' }
LmSugiyamaLayoutTest >> testGreedyCycleRemoverReversesOneEdgeBreakingTwoCycles [

	| graph mapping |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #a ) #( #b #d ) #( #d #a ) ).
	mapping := LmGreedyCycleRemover new acyclicConnectionsOf: (LmLevel childrenOf: graph).
	self assert: (self reversedIn: mapping) equals: { (#a -> #b) }
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testIncomingEdgeOrderKeepsTheSourcesInTheOrderOfTheEdges [

	| free layout |
	free := LmSugiyamaLayout new.
	self assert: (self xOf: #a in: self incomingGraph with: free) < (self xOf: #b in: self incomingGraph with: free).
	layout := LmSugiyamaLayout new
		          edgeOrder: #incoming;
		          yourself.
	self assert: (self xOf: #b in: self incomingGraph with: layout) < (self xOf: #a in: self incomingGraph with: layout)
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLayeringCountsCrossings [

	| graph level layering |
	graph := self crossedGraph.
	level := LmLevel childrenOf: graph.
	layering := LmLayering
		            level: level
		            layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	self assert: layering crossingCount equals: 1
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLeftRightLongEdgeBendsFollowTheColumns [
	"The long edge crosses the column of b straight, at the height of its center: it enters and leaves the column on the borders of b."

	| graph result edge points b |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	graph layout orientation: #leftRight.
	result := graph computeLayout.
	edge := graph edges detect: [ :each | each connects: (graph nodeFor: #a) to: (graph nodeFor: #c) ].
	points := result absolutePointsOf: edge.
	b := result boundsOfModel: #b.
	self assert: points size equals: 4.
	self assert: (points second x - b left) abs < 0.001.
	self assert: (points third x - b right) abs < 0.001.
	self assert: points second y equals: points third y
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testLeftRightMaximumLayerWidthNarrowsTheHeight [

	| bounded free |
	bounded := self binaryTreeOf: 20 @ 30.
	bounded layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 maximumLayerWidth: 300;
		 yourself).
	free := self binaryTreeOf: 20 @ 30.
	free layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 yourself).
	self assert: bounded computeLayout extent y < free computeLayout extent y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLeftRightOrientationPutsLayersInColumns [

	| graph result a b |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #leftRight.
	result := graph computeLayout.
	a := (result boundsOfModel: #a) floatCenter.
	b := (result boundsOfModel: #b) floatCenter.
	self assert: b x - a x equals: 30 + 20.
	self assert: b y equals: a y
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLongEdgeBendsOncePerCrossedLayer [
	"The edge from a to d crosses the layers of b and c straight down, entering and leaving each one on the band of its nodes (10 high, centered at 45 and 85)."

	| graph result edge points |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #a #d ) ).
	edge := graph edges last.
	result := graph computeLayout.
	points := (result routeOf: edge) points.
	self assert: points size equals: 6.
	self assert: ((points collect: [ :each | each y ]) copyFrom: 2 to: 5) equals: #( 40 50 80 90 ).
	self assert: (points copyFrom: 2 to: 5) asSet size equals: 4
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> testLongestPathLayererKeepsMinimumLengths [

	| layers |
	layers := self layersOf: self chainWithAMinimumLength with: LmLongestPathLayerer new.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 4 5 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testLongestPathPutsANodeBelowItsDeepestPredecessor [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	level := LmLevel childrenOf: graph.
	layers := LmLongestPathLayerer new layersOf: level connections: level connections.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: (graph nodeFor: each) ]) equals: #( 1 2 3 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testMaximumLayerWidthIsANumberParameterOffByDefault [

	| parameter |
	parameter := LmSugiyamaLayout parameters detect: [ :each | each selector = #maximumLayerWidth ].
	self assert: parameter kind equals: #number.
	self assert: parameter default equals: 0.
	self assert: parameter minimum equals: 0
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testMaximumLayerWidthIsUnusedByDefault [

	self assert: LmSugiyamaLayout new maximumLayerWidth equals: 0
]

{ #category : 'tests - maximum layer width' }
LmSugiyamaLayoutTest >> testMaximumLayerWidthNarrowsAWideGraph [
	"The layers keep within the width, but the coordinates spread them again: the drawing is narrower than without a limit, not as narrow as the limit (see the plan of the layout advisor)."

	self assert: (self widthOf: (self binaryTreeOf: 30 @ 20) with: (LmSugiyamaLayout new
		  maximumLayerWidth: 300;
		  yourself)) < (self widthOf: (self binaryTreeOf: 30 @ 20) with: LmSugiyamaLayout new)
]

{ #category : 'tests - model order' }
LmSugiyamaLayoutTest >> testModelOrderIsFreeByDefault [

	self assert: LmSugiyamaLayout new modelOrder equals: #free
]

{ #category : 'tests - width' }
LmSugiyamaLayoutTest >> testNarrowestWidthLeavesTheLayoutUnchanged [

	| layout |
	layout := LmSugiyamaLayout new.
	layout narrowestWidthOf: (LmLevel childrenOf: LmSugiyamaLayout samplePackages graph).
	self assert: layout maximumLayerWidth equals: 0
]

{ #category : 'tests - width' }
LmSugiyamaLayoutTest >> testNarrowestWidthLiesBetweenTheLowerBoundAndTheNaturalWidth [

	| level layout narrowest |
	level := LmLevel childrenOf: LmSugiyamaLayout samplePackages graph.
	layout := LmSugiyamaLayout new.
	narrowest := layout narrowestWidthOf: level.
	self assert: narrowest >= ((LmGraphProfile on: level) minimumLayerWidthGap: 20 concentrating: false).
	self assert: narrowest < (layout place: level) bounds width
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> testNoLoopRoomWithLoopSizeZero [

	self
		assert: (self gapBetweenAAndCWith: (LmSugiyamaLayout new
			  loopSize: 0;
			  yourself))
		closeTo: LmSugiyamaLayout new nodeGap
]

{ #category : 'tests - labels' }
LmSugiyamaLayoutTest >> testNoNodeOverlapsALabel [

	| graph result label |
	graph := self labelledGraphWith: LmSugiyamaLayout new.
	result := graph computeLayout.
	label := (result routeOf: graph edges first) labelBounds.
	#( #a #b #c ) do: [ :each | self deny: ((result absoluteBoundsOfModel: each) intersects: label) ]
]

{ #category : 'tests - labels' }
LmSugiyamaLayoutTest >> testNoNodeOverlapsALabelWithLayersAsColumns [

	| graph result label |
	graph := self labelledGraphWith: (LmSugiyamaLayout new
		          orientation: #leftRight;
		          yourself).
	result := graph computeLayout.
	label := (result routeOf: graph edges first) labelBounds.
	#( #a #b #c ) do: [ :each | self deny: ((result absoluteBoundsOfModel: each) intersects: label) ]
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testNoSweepKeepsTheOrderOfTheGraph [

	| graph result |
	graph := self graphWithEdges: #( #( #a1 #b1 ) #( #a2 #b2 ) #( #a1 #b2 ) #( #a2 #b1 ) ).
	graph layout sweeps: 0.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b1) left < (result boundsOfModel: #b2) left
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> testNodeAndDummyAreSeparatedByHalfOfEachGap [

	| layering node dummy |
	layering := LmLayering instanceWithLongEdge.
	layering edgeGap: 4.
	node := layering level nodes first.
	dummy := (layering layers flatCollect: [ :each | each ]) detect: [ :each | each isKindOf: LmDummyVertex ].
	self assert: (layering separationBetween: node and: dummy nodeGap: 30) equals: 20 / 2 + 15 + 2
]

{ #category : 'tests - groups' }
LmSugiyamaLayoutTest >> testNodesOfAGroupAreAligned [

	| layout |
	layout := LmSugiyamaLayout new
		          groupBlock: [ :model | (#( #a #b #c ) includes: model) ifTrue: [ #chain ] ];
		          yourself.
	self assert: (self xsOf: #( #a #b #c ) in: self zigzagGraph with: layout) asSet size equals: 1
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testNodesOfALayerKeepTheGap [

	| graph result |
	graph := self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #r #c ) ).
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) left - (result boundsOfModel: #a) right >= 10.
	self assert: (result boundsOfModel: #c) left - (result boundsOfModel: #b) right >= 10
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testOutgoingEdgeOrderHoldsForLongEdges [
	"r points to c, two layers down, before b: its edge passes left of b."

	| graph result route |
	graph := self graphWithEdges: #( #( #r #c ) #( #r #b ) #( #s #b ) #( #b #c ) #( #s #x ) ) nodes: #( #s #r #x #b #c ).
	graph layout: (LmSugiyamaLayout new
		 edgeOrder: #outgoing;
		 yourself).
	result := graph computeLayout.
	route := result routeOf: (graph edges detect: [ :each | each source model = #r and: [ each target model = #c ] ]).
	self assert: (self xOf: route points atY: (result boundsOfModel: #b) center y) < (result boundsOfModel: #b) center x
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testOutgoingEdgeOrderHoldsWithTheBarycenterReducer [

	| layout |
	layout := LmSugiyamaLayout instanceBarycenter
		          edgeOrder: #outgoing;
		          yourself.
	self assert: (self xOf: #b in: self outgoingGraph with: layout) < (self xOf: #a in: self outgoingGraph with: layout)
]

{ #category : 'tests - edge order' }
LmSugiyamaLayoutTest >> testOutgoingEdgeOrderKeepsTheTargetsInTheOrderOfTheEdges [

	| layout |
	layout := LmSugiyamaLayout new
		          edgeOrder: #outgoing;
		          yourself.
	self assert: (self xOf: #b in: self outgoingGraph with: layout) < (self xOf: #a in: self outgoingGraph with: layout)
]

{ #category : 'tests - phases' }
LmSugiyamaLayoutTest >> testPhaseNameFollowsThePhaseGiven [

	| layout |
	layout := LmSugiyamaLayout new.
	layout layerer: LmLongestPathLayerer new.
	self assert: layout layering equals: #longestPath
]

{ #category : 'tests - phases' }
LmSugiyamaLayoutTest >> testPhasesAreChoiceParameters [

	| parameters |
	parameters := LmSugiyamaLayout parameters.
	{
		(#cycleRemoval -> #( #depthFirst #greedy )).
		(#layering -> #( #networkSimplex #longestPath #shortEdges )).
		(#crossingReduction -> #( #median #barycenter )).
		(#coordinateAssignment -> #( #brandesKoepf #simple )) } do: [ :each |
		self assert: (parameters detect: [ :parameter | parameter selector = each key ]) choices asArray equals: each value ]
]

{ #category : 'tests - phases' }
LmSugiyamaLayoutTest >> testPhasesOfANewLayoutHaveTheirDefaultNames [

	| layout |
	layout := LmSugiyamaLayout new.
	self assert: layout cycleRemoval equals: #depthFirst.
	self assert: layout layering equals: #networkSimplex.
	self assert: layout crossingReduction equals: #median.
	self assert: layout coordinateAssignment equals: #brandesKoepf
]

{ #category : 'tests - model order' }
LmSugiyamaLayoutTest >> testPreviousModelOrderKeepsTheOrderOfThePreviousDrawing [
	"The Monticello sample reorders two nodes when laid out again from itself with a free order (crossing reduction is not idempotent)."

	| graph first second |
	graph := LmSugiyamaLayout sampleMonticello graph.
	graph layout modelOrder: #previous.
	first := graph computeLayout.
	second := graph computeLayoutFrom: first.
	self assertCollection: (self rowsOf: graph nodes in: second) hasSameElements: (self rowsOf: graph nodes in: first)
]

{ #category : 'tests - model order' }
LmSugiyamaLayoutTest >> testPreviousModelOrderWithoutAPreviousResultIsFree [

	| free previous |
	free := LmSugiyamaLayout samplePackages graph computeLayout.
	previous := LmSugiyamaLayout samplePackages graph.
	previous layout modelOrder: #previous.
	self assert: previous computeLayout metrics crossings equals: free metrics crossings
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testRightLeftOrientationPutsTargetsOnTheLeft [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) ).
	graph layout orientation: #rightLeft.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) right < (result boundsOfModel: #a) left
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererKeepsEdgesPointingDown [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) #( #x #d ) #( #y #x ) #( #d #e ) #( #z #e ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (level connections allSatisfy: [ :each | (layers at: each key) < (layers at: each value) ])
]

{ #category : 'tests - layering' }
LmSugiyamaLayoutTest >> testShortEdgesLayererKeepsMinimumLengths [

	| layers |
	layers := self layersOf: self chainWithAMinimumLength with: LmShortEdgesLayerer new.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 4 5 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererNeverLengthensEdges [

	| graph level longest short |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #x #d ) #( #y #d ) #( #y #c ) #( #d #e ) #( #z #e ) ).
	level := LmLevel childrenOf: graph.
	longest := self totalLengthOf: (LmLongestPathLayerer new layersOf: level connections: level connections) in: level.
	short := self totalLengthOf: (LmShortEdgesLayerer new layersOf: level connections: level connections) in: level.
	self assert: short < longest
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererSinksASourceNextToItsSuccessor [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #x #d ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (#( #a #b #c #d #x ) collect: [ :each | layers at: (graph nodeFor: each) ]) equals: #( 1 2 3 4 3 )
]

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testShortEdgesLayererStartsAtLayerOne [

	| graph level layers |
	graph := self graphWithEdges: #( #( #a #b ) #( #x #b ) ).
	level := LmLevel childrenOf: graph.
	layers := LmShortEdgesLayerer new layersOf: level connections: level connections.
	self assert: (layers values inject: layers values first into: [ :min :each | min min: each ]) equals: 1
]

{ #category : 'tests - edge gap' }
LmSugiyamaLayoutTest >> testSmallerEdgeGapPacksLongEdgesCloser [

	| wide narrow |
	wide := self middleLayerWidthWith: LmSugiyamaLayout new.
	narrow := self middleLayerWidthWith: (LmSugiyamaLayout new
		           edgeGap: 2;
		           yourself).
	self assert: narrow < wide
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> testTheLoopDoesNotCrossItsNeighbor [

	| graph result c loop |
	graph := self loopGraph.
	graph layout: LmSugiyamaLayout new.
	result := graph computeLayout.
	c := result boundsOfModel: #c.
	loop := graph edges detect: [ :each | each isLoop ].
	(result absoluteWaypointsOf: loop) do: [ :each | self deny: (c containsPoint: each) ]
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> testWithLayersAsColumnsALoopMakesRoomBelowItsNode [

	| result a c |
	result := self columnsLoopResult.
	a := result boundsOfModel: #a.
	c := result boundsOfModel: #c.
	self assert: (c top - a bottom max: a top - c bottom) >= (LmSugiyamaLayout new nodeGap + LmSugiyamaLayout new loopSize)
]

{ #category : 'tests - loops' }
LmSugiyamaLayoutTest >> testWithLayersAsColumnsTheLoopGoesBelowItsNode [

	| result a loop points |
	result := self columnsLoopResult.
	a := result boundsOfModel: #a.
	loop := result graph edges detect: [ :each | each isLoop ].
	points := result absolutePointsOf: loop.
	self assert: points last y equals: a bottom.
	self assert: (points inject: points first y into: [ :max :each | max max: each y ]) > a bottom.
	points do: [ :each | self assert: each y >= a top ]
]

{ #category : 'tests - groups' }
LmSugiyamaLayoutTest >> testWithoutGroupsTheChainZigzags [

	self assert: (self xsOf: #( #a #b #c ) in: self zigzagGraph with: LmSugiyamaLayout new) asSet size > 1
]

{ #category : 'tests - wrapping' }
LmSugiyamaLayoutTest >> testWrappingComesCloseToTheAspectRatio [

	| result ratio |
	result := LmSugiyamaLayout sampleLongPipelineWrapped graph computeLayout.
	ratio := result extent x / result extent y.
	self assert: (ratio / 1.33) ln abs < 0.3.
	self assert: result metrics crossings equals: 0.
	self assert: (LmLayoutMetrics new nodeCrossingsIn: result) equals: 0
]

{ #category : 'tests - wrapping' }
LmSugiyamaLayoutTest >> testWrappingCutsWhereFewEdgesCross [
	"The pipeline is cut between s6 and s7 and between s12 and s13, where one edge crosses, not through a check."

	| graph result |
	graph := LmSugiyamaLayout sampleLongPipelineWrapped graph.
	result := graph computeLayout.
	self assert: (result absoluteBoundsOf: (graph nodeFor: #s7)) top equals: (result absoluteBoundsOf: (graph nodeFor: #s1)) top.
	self assert: (result absoluteBoundsOf: (graph nodeFor: #s13)) top equals: (result absoluteBoundsOf: (graph nodeFor: #s1)) top
]

{ #category : 'tests - wrapping' }
LmSugiyamaLayoutTest >> testWrappingIsOffByDefault [

	self assert: LmSugiyamaLayout new aspectRatio equals: 0.0.
	self assert: LmSugiyamaLayout sampleLongPipeline graph computeLayout extent y > 900
]

{ #category : 'tests - wrapping' }
LmSugiyamaLayoutTest >> testWrappingLeftRightWrapsIntoRows [

	| graph result |
	graph := LmSugiyamaLayout sampleLongPipeline graph.
	graph layout
		orientation: #leftRight;
		aspectRatio: 1.33.
	result := graph computeLayout.
	self assert: (result extent x / result extent y / 1.33) ln abs < 0.4
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> totalLengthOf: aDictionary in: aLevel [
	"Answer the number of layers crossed by all the connections of aLevel, given the layers of aDictionary."

	^ aLevel connections inject: 0 into: [ :sum :each | sum + ((aDictionary at: each value) - (aDictionary at: each key)) abs ]
]

{ #category : 'tests - concentrate' }
LmSugiyamaLayoutTest >> waypointsFrom: aSymbol in: aGraph [

	| result |
	result := aGraph computeLayout.
	^ aGraph edges
		  select: [ :each | each source model = aSymbol and: [ each target model ~= #b ] ]
		  thenCollect: [ :each | result absoluteWaypointsOf: each ]
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> widthOf: aGraph with: aLayout [

	aGraph layout: aLayout.
	^ aGraph computeLayout extent x
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> xOf: aSequenceOfPoints atY: aNumber [
	"Answer the x of the polyline aSequenceOfPoints where it crosses the height aNumber."

	aSequenceOfPoints overlappingPairsDo: [ :p :q |
		(aNumber between: (p y min: q y) and: (p y max: q y)) ifTrue: [
			p y = q y ifTrue: [ ^ p x ].
			^ p x + ((q x - p x) * ((aNumber - p y) / (q y - p y))) ] ].
	^ self error: 'The polyline does not reach this height'
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> xOf: aModel in: aGraph with: aLayout [

	aGraph layout: aLayout.
	^ (aGraph computeLayout boundsOfModel: aModel) center x
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> xsOf: aCollectionOfModels in: aGraph with: aLayout [

	| result |
	aGraph layout: aLayout.
	result := aGraph computeLayout.
	^ aCollectionOfModels collect: [ :each | (result boundsOfModel: each) center x ]
]

{ #category : 'private' }
LmSugiyamaLayoutTest >> zigzagGraph [
	"a -> b -> c, pulled apart by p, q, r and s: without groups, a, b and c are at different x."

	^ self
		  graphWithEdges: #( #( #a #b ) #( #b #c ) #( #p #b ) #( #p #q ) #( #p #r ) #( #q #c ) #( #r #c ) #( #a #s ) #( #s #c ) )
		  nodes: #( #a #p #b #q #r #s #c )
]
