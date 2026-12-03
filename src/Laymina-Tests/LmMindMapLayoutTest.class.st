"
I check that `LmMindMapLayout` puts each root between its two sides, splits its children between the sides by subtree size or by a side block, grows each side as a tidy tree away from the root, and stacks the mind maps of several roots without overlap.

## Design Rationale

- The tests compare node centers on the layout result, so they do not depend on where the drawing is translated.
"
Class {
	#name : 'LmMindMapLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmMindMapLayoutTest >> graphWith: aLayout edges: anArray [
	"A graph of nodes 20 @ 10 joined by the edges of anArray (pairs of models), laid out by aLayout; nodes are added in the order they first appear."

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	anArray do: [ :each |
		each do: [ :model | (graph includesModel: model) ifFalse: [ graph addNode: model extent: 20 @ 10 ] ].
		graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testASingleNodeIsPlaced [

	| graph |
	graph := LmGraph new.
	graph layout: LmMindMapLayout new.
	graph addNode: #a extent: 20 @ 10.
	self assert: (graph computeLayout boundsOfModel: #a) extent equals: 20 @ 10
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testChildrenAreSplitBySubtreeSize [

	| result root |
	result := (self graphWith: LmMindMapLayout new edges: self topicEdges) computeLayout.
	root := self xOf: #r in: result.
	self assert: (self xOf: #a in: result) > root.
	#( #b #c #d ) do: [ :each | self assert: (self xOf: each in: result) < root ]
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testChildrenKeepTheLevelGapFromTheRoot [

	| result |
	result := (self
		           graphWith: (LmMindMapLayout new
			            verticalGap: 50;
			            yourself)
		           edges: self topicEdges) computeLayout.
	self assert: (result boundsOfModel: #a) left - (result boundsOfModel: #r) right equals: 50.
	self assert: (result boundsOfModel: #r) left - (result boundsOfModel: #b) right equals: 50
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testEachSideGrowsAwayFromTheRoot [

	| result |
	result := (self graphWith: LmMindMapLayout new edges: self topicEdges) computeLayout.
	#( #a1 #a2 #a3 ) do: [ :each | self assert: (self xOf: each in: result) > (self xOf: #a in: result) ].
	result := (self
		           graphWith: (LmMindMapLayout new
			            leftSide: [ :model | model = #a ];
			            yourself)
		           edges: self topicEdges) computeLayout.
	#( #a1 #a2 #a3 ) do: [ :each | self assert: (self xOf: each in: result) < (self xOf: #a in: result) ]
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testLeftSideBlockChoosesTheSide [

	| result root |
	result := (self
		           graphWith: (LmMindMapLayout new
			            leftSide: [ :model | #( #b #c ) includes: model ];
			            yourself)
		           edges: self topicEdges) computeLayout.
	root := self xOf: #r in: result.
	#( #b #c ) do: [ :each | self assert: (self xOf: each in: result) < root ].
	#( #a #d ) do: [ :each | self assert: (self xOf: each in: result) > root ]
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testNoNodesOverlap [

	| result models |
	result := (self graphWith: LmMindMapLayout new edges: self topicEdges) computeLayout.
	models := #( #r #a #b #c #d #a1 #a2 #a3 ).
	models do: [ :x |
		models do: [ :y | x == y ifFalse: [ self deny: ((result boundsOfModel: x) intersects: (result boundsOfModel: y)) ] ] ]
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testRootIsBetweenItsTwoSides [

	| result root lefts rights |
	result := (self graphWith: LmMindMapLayout new edges: self topicEdges) computeLayout.
	root := self xOf: #r in: result.
	lefts := #( #a #b #c #d ) select: [ :each | (self xOf: each in: result) < root ].
	rights := #( #a #b #c #d ) select: [ :each | (self xOf: each in: result) > root ].
	self assert: lefts isNotEmpty.
	self assert: rights isNotEmpty.
	self assert: lefts size + rights size equals: 4
]

{ #category : 'tests' }
LmMindMapLayoutTest >> testRootsGetMindMapsThatDoNotOverlap [

	| result models |
	result := (self graphWith: LmMindMapLayout new edges: #( #( #r #a ) #( #r #b ) #( #s #x ) #( #s #y ) )) computeLayout.
	models := #( #r #a #b #s #x #y ).
	models do: [ :x |
		models do: [ :y | x == y ifFalse: [ self deny: ((result boundsOfModel: x) intersects: (result boundsOfModel: y)) ] ] ]
]

{ #category : 'private' }
LmMindMapLayoutTest >> topicEdges [
	"A root r with children a (holding a1, a2, a3), b, c and d."

	^ #( #( #r #a ) #( #r #b ) #( #r #c ) #( #r #d ) #( #a #a1 ) #( #a #a2 ) #( #a #a3 ) )
]

{ #category : 'private' }
LmMindMapLayoutTest >> xOf: aModel in: aResult [

	^ (aResult boundsOfModel: aModel) floatCenter x
]
