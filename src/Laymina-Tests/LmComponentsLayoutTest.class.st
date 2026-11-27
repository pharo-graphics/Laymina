"
I check that `LmComponentsLayout` places each connected component with its component layout and the components with its arrangement layout, that isolated nodes are components of their own, that waypoints move with their component, and that new layouts do not share their nested layouts.
"
Class {
	#name : 'LmComponentsLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmComponentsLayoutTest >> layOutTwoChainsArrangedBy: anArrangementLayout [
	"Lay out the chains a -> b and c -> d of 10 @ 10 nodes, each chain as a vertical line without gap, the chains arranged by anArrangementLayout with a gap of 10; answer the result."

	| graph |
	graph := LmGraph new.
	graph layout: (LmComponentsLayout new
		 componentLayout: (LmVerticalLineLayout new
			  gap: 0;
			  yourself);
		 arrangementLayout: (anArrangementLayout
			  gap: 10;
			  yourself);
		 yourself).
	graph nodes: #( #a #b #c #d ) extent: [ :each | 10 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #c toModel: #d.
	^ graph computeLayout
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testAnotherArrangementLayoutPlacesTheComponentsOtherwise [

	| result |
	result := self layOutTwoChainsArrangedBy: LmVerticalLineLayout new.
	self assert: (#( #c #d ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 30).
		(0 @ 40) }
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testArrangementLayoutPlacesTheComponents [

	| result |
	result := self layOutTwoChainsArrangedBy: LmHorizontalLineLayout new.
	self assert: (#( #c #d ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(20 @ 0).
		(20 @ 10) }
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testComponentLayoutPlacesTheNodesOfEachComponent [

	| result |
	result := self layOutTwoChainsArrangedBy: LmHorizontalLineLayout new.
	self assert: (#( #a #b ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(0 @ 10) }
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testIsolatedNodesAreComponentsOfTheirOwn [

	| graph result |
	graph := LmGraph new.
	graph layout: (LmComponentsLayout new
		 componentLayout: LmVerticalLineLayout new;
		 arrangementLayout: (LmHorizontalLineLayout new
			  gap: 5;
			  yourself);
		 yourself).
	graph nodes: #( 1 2 3 ) extent: [ :each | 10 @ 10 ].
	result := graph computeLayout.
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(15 @ 0).
		(30 @ 0) }
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testNewLayoutsDoNotShareTheirNestedLayouts [

	self deny: LmComponentsLayout new componentLayout identicalTo: LmComponentsLayout new componentLayout
]

{ #category : 'tests' }
LmComponentsLayoutTest >> testWaypointsMoveWithTheirComponent [

	| graph result longEdge waypoints |
	graph := LmGraph new.
	graph layout: (LmComponentsLayout new
		 componentLayout: LmSugiyamaLayout new;
		 arrangementLayout: LmHorizontalLineLayout new;
		 yourself).
	graph nodes: #( #x #a #b #c ) extent: [ :each | 10 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	result := graph computeLayout.
	longEdge := graph edges detect: [ :each | each source model = #a and: [ each target model = #c ] ].
	waypoints := result absoluteWaypointsOf: longEdge.
	self denyEmpty: waypoints.
	self assert: (waypoints allSatisfy: [ :each | each x > (result absoluteBoundsOfModel: #x) right ])
]
