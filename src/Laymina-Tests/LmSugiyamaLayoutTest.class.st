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
LmSugiyamaLayoutTest >> crossedGraph [
	"In insertion order, a1-b2 and a2-b1 cross."

	| graph |
	graph := self graphWithEdges: #(  ).
	#( #a1 #a2 #b1 #b2 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #a1 toModel: #b2.
	graph addEdgeFromModel: #a2 toModel: #b1.
	^ graph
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

{ #category : 'tests' }
LmSugiyamaLayoutTest >> testEdgesPointDownward [

	| graph result |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #a #c ) ).
	result := graph computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 40 80 )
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
LmSugiyamaLayoutTest >> testLongEdgeBendsOncePerCrossedLayer [

	| graph result edge |
	graph := self graphWithEdges: #( #( #a #b ) #( #b #c ) #( #c #d ) #( #a #d ) ).
	edge := graph edges last.
	result := graph computeLayout.
	self assert: (result routeOf: edge) points size equals: 4.
	self assert: (((result routeOf: edge) points collect: [ :each | each y ]) copyFrom: 2 to: 3) equals: #( 45 85 )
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
LmSugiyamaLayoutTest >> testNodesOfALayerKeepTheGap [

	| graph result |
	graph := self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #r #c ) ).
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) left - (result boundsOfModel: #a) right >= 10.
	self assert: (result boundsOfModel: #c) left - (result boundsOfModel: #b) right >= 10
]
