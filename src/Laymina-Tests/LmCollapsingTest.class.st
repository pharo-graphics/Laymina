Class {
	#name : 'LmCollapsingTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmCollapsingTest >> ends: aGraph [

	^ aGraph edges collect: [ :each | each source model -> each target model ] as: Array
]

{ #category : 'helpers' }
LmCollapsingTest >> graph [
	"p holds p1 and p2, q holds q1, x is a leaf; p1 -> p2 inside p, p1 -> q1 and p2 -> q1 from p to q, x -> p2 and x -> q1."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #p #q #x ) extent: [ :each | 30 @ 20 ] children: [ :each |
		(Dictionary newFrom: {
			 (#p -> #( #p1 #p2 )).
			 (#q -> #( #q1 )) }) at: each ifAbsent: [ #(  ) ] ].
	graph
		addEdgeFromModel: #p1 toModel: #p2;
		addEdgeFromModel: #p1 toModel: #q1;
		addEdgeFromModel: #p2 toModel: #q1;
		addEdgeFromModel: #x toModel: #p2;
		addEdgeFromModel: #x toModel: #q1.
	^ graph
]

{ #category : 'tests' }
LmCollapsingTest >> testCollapsedNodeIsALeafAndHidesItsDescendants [

	| collapsed |
	collapsed := self graph collapsing: #( #p ).
	self assert: (collapsed nodeFor: #p) isLeaf.
	self assert: (collapsed nodeFor: #p) extent equals: 30 @ 20.
	self deny: (collapsed includesModel: #p1).
	self deny: (collapsed includesModel: #p2).
	self assert: (collapsed includesModel: #q1)
]

{ #category : 'tests' }
LmCollapsingTest >> testCollapsingLeavesTheGraphAsItIs [

	| graph |
	graph := self graph.
	graph collapsing: #( #p ).
	self assert: graph nodes size equals: 6.
	self assert: graph edges size equals: 5.
	self deny: (graph nodeFor: #p) isLeaf
]

{ #category : 'tests' }
LmCollapsingTest >> testCollapsingNothingCopiesTheGraph [

	| graph copy |
	graph := self graph.
	copy := graph collapsing: #(  ).
	self assert: (copy nodes collect: [ :each | each model ] as: Array) equals: (graph nodes collect: [ :each | each model ] as: Array).
	self assert: (self ends: copy) equals: (self ends: graph).
	self assert: copy computeLayout extent equals: graph computeLayout extent
]

{ #category : 'tests' }
LmCollapsingTest >> testCollapsingTwoNodesMergesTheEdgesBetweenThem [

	| collapsed |
	collapsed := self graph collapsing: #( #p #q ).
	self assertCollection: (self ends: collapsed) hasSameElements: {
		(#p -> #q).
		(#x -> #p).
		(#x -> #q) }.
	self assert: (collapsed edges detect: [ :each | each source model = #p ]) weight equals: 2
]

{ #category : 'tests' }
LmCollapsingTest >> testEdgesToHiddenNodesAreRedirectedAndMerged [

	| collapsed merged |
	collapsed := self graph collapsing: #( #p ).
	self assertCollection: (self ends: collapsed) hasSameElements: {
		(#p -> #q1).
		(#x -> #p).
		(#x -> #q1) }.
	merged := collapsed edges detect: [ :each | each source model = #p ].
	self assert: merged weight equals: 2.
	self assert: merged model size equals: 2
]

{ #category : 'tests' }
LmCollapsingTest >> testHiddenNodesShrinkIntoTheCollapsedNode [
	"From the graph to the graph with p collapsed: p1 starts where it was and ends at the center of p, while p moves as a kept node; expanding goes the other way."

	| expanded collapsed transition back |
	expanded := self graph computeLayout.
	collapsed := (self graph collapsing: #( #p )) computeLayoutFrom: expanded.
	transition := LmResultTransition from: expanded to: collapsed.
	self assert: (transition absoluteBoundsOfModel: #p1 at: 0) equals: (expanded absoluteBoundsOfModel: #p1).
	self assert: (transition absoluteBoundsOfModel: #p1 at: 1) equals: ((collapsed absoluteBoundsOfModel: #p) center extent: 0 @ 0).
	self assert: (transition opacityOfModel: #p1 at: 1) equals: 0.
	back := LmResultTransition from: collapsed to: expanded.
	self assert: (back absoluteBoundsOfModel: #p2 at: 0) equals: ((collapsed absoluteBoundsOfModel: #p) center extent: 0 @ 0).
	self assert: (back absoluteBoundsOfModel: #p2 at: 1) equals: (expanded absoluteBoundsOfModel: #p2).
	self
		assert: (back boundsOfModel: #p2 at: 0.5) origin
		equals: (back absoluteBoundsOfModel: #p2 at: 0.5) origin - (back absoluteBoundsOfModel: #p at: 0.5) origin
]
